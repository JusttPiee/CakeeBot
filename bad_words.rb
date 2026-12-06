# The bad word lists, and the check that runs on every message.
#
# There are two lists:
# - the global list (badwords.txt): checked in every server. Only the web UI changes it.
# - one list per server (badwords/<server id>.txt): changed with !badword in that server, or in the web UI.
# Both files have one word (or phrase) per line, so they can be edited by hand.
#
# A word is never in both lists: a server can't add a global word, and adding a global word
# removes it from every server list.
require 'fileutils'
require_relative './data_paths'

MAX_BAD_WORD_LENGTH = 100

# Where the two kinds of list live. Tests pass temp paths; the bot uses default_bad_word_lists.
BadWordLists = Struct.new(:global_file, :server_dir)

def default_bad_word_lists
  BadWordLists.new(BAD_WORDS_FILE, SERVER_BAD_WORDS_DIR)
end

# The bot and the web UI run in the same process, so one lock keeps two changes from overwriting each other
BAD_WORDS_LOCK = Mutex.new

# --- checking input ---

# Why a word can't be added, or nil when it's fine
def bad_word_error(text)
  text = text.to_s
  return "A bad word can't contain a line break." if text.include?("\n") || text.include?("\r")

  word = normalize_bad_word(text)
  return "Please enter a word." if word.empty?
  return "A bad word can be at most #{MAX_BAD_WORD_LENGTH} characters." if word.length > MAX_BAD_WORD_LENGTH

  nil
end

# The one form a word is stored and compared in: same accents encoding (NFC), lowercase, single spaces
def normalize_bad_word(text)
  text.to_s.unicode_normalize(:nfc).downcase.strip.split(/\s+/).join(' ')
end

# --- reading and writing the files ---

def read_word_list(path)
  return [] unless File.exist?(path)

  # BOM|UTF-8 drops the mark Notepad may put at the start; scrub replaces bytes that are not UTF-8
  # (a file saved in the Windows codepage), so one bad line can't break the check for every message.
  lines = File.readlines(path, encoding: 'BOM|UTF-8').map(&:scrub)
  words = lines.map { |line| normalize_bad_word(line) }
  words.reject(&:empty?).uniq
end

# Written to a temp file first, then renamed: a crash never leaves a half-written list
def write_word_list(path, words)
  FileUtils.mkdir_p(File.dirname(path))
  temp_path = "#{path}.tmp"
  File.write(temp_path, words.map { |word| "#{word}\n" }.join, encoding: 'UTF-8')
  rename_with_retry(temp_path, path)
end

# Windows refuses to replace a file while another thread is reading it (the check runs on every
# message), so wait a moment and try again. After the last try the error goes up to the caller.
def rename_with_retry(from, to, tries: 5)
  File.rename(from, to)
rescue Errno::EACCES
  tries -= 1
  raise if tries.zero?

  sleep 0.05
  retry
end

# The server id becomes part of a file name, so only digits are allowed
def server_bad_words_file(lists, server_id)
  raise ArgumentError, "not a server id: #{server_id.inspect}" unless server_id.to_s.match?(/\A\d+\z/)

  File.join(lists.server_dir, "#{server_id}.txt")
end

def global_bad_words(lists)
  read_word_list(lists.global_file)
end

def server_bad_words(lists, server_id)
  read_word_list(server_bad_words_file(lists, server_id))
end

# Every word to check in a server. nil (a DM) = the global list only.
def words_to_check(lists, server_id)
  words = global_bad_words(lists)
  words += server_bad_words(lists, server_id) unless server_id.nil?
  words.uniq
end

# --- changing the server lists ---

def add_server_bad_word(lists, server_id, word)
  word = normalize_bad_word(word)
  BAD_WORDS_LOCK.synchronize do
    return :in_global_list if global_bad_words(lists).include?(word)

    words = server_bad_words(lists, server_id)
    return :already_listed if words.include?(word)

    write_word_list(server_bad_words_file(lists, server_id), words + [word])
    :added
  end
end

def remove_server_bad_word(lists, server_id, word)
  word = normalize_bad_word(word)
  BAD_WORDS_LOCK.synchronize do
    words = server_bad_words(lists, server_id)
    if words.include?(word)
      write_word_list(server_bad_words_file(lists, server_id), words - [word])
      :removed
    elsif global_bad_words(lists).include?(word)
      :in_global_list
    else
      :not_listed
    end
  end
end

# --- changing the global list ---

def add_global_bad_word(lists, word)
  word = normalize_bad_word(word)
  BAD_WORDS_LOCK.synchronize do
    words = global_bad_words(lists)
    return :already_listed if words.include?(word)

    write_word_list(lists.global_file, words + [word])
    remove_word_from_server_lists(lists, word)
    :added
  end
end

def remove_global_bad_word(lists, word)
  word = normalize_bad_word(word)
  BAD_WORDS_LOCK.synchronize do
    words = global_bad_words(lists)
    return :not_listed unless words.include?(word)

    write_word_list(lists.global_file, words - [word])
    :removed
  end
end

# A word that just became global is taken out of every server list, so the two never repeat each other
def remove_word_from_server_lists(lists, word)
  Dir.glob(File.join(lists.server_dir, '*.txt')).each do |path|
    words = read_word_list(path)
    write_word_list(path, words - [word]) if words.include?(word)
  end
end

# --- the check ---

# Whole words only: "ass" is found in "you ass!" but not in "class".
# [[:alnum:]] knows Vietnamese letters (đ, ư, ồ...); Ruby's \b only knows English ones.
def bad_word_pattern(word)
  parts = word.split(' ').map { |part| Regexp.escape(part) }
  Regexp.new("(?<![[:alnum:]])#{parts.join('\s+')}(?![[:alnum:]])")
end

def contains_bad_word?(message, words)
  text = message.to_s.unicode_normalize(:nfc).downcase
  words.any? { |word| text.match?(bad_word_pattern(word)) }
end
