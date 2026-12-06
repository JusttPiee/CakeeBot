# What !badword add / remove / list answers. The command only changes the list of the server it is
# typed in; the global list is shown, but only the web UI can change it (see bad_words.rb).
# cakee.rb checks the admin permission and sends the reply; this file only builds the text.
require_relative './bad_words'

def badword_command_reply(lists, server_id, action, word_text)
  case action
  when 'add' then badword_add_reply(lists, server_id, word_text)
  when 'remove' then badword_remove_reply(lists, server_id, word_text)
  when 'list' then badword_list_reply(lists, server_id)
  else "❓ Invalid command '#{action}'."
  end
end

def badword_add_reply(lists, server_id, word_text)
  error = bad_word_error(word_text)
  return "❗ #{error}" if error

  word = normalize_bad_word(word_text)
  case add_server_bad_word(lists, server_id, word)
  when :added then "✅ Added '#{word}' to this server's list."
  when :already_listed then "❗ '#{word}' is already in this server's list."
  when :in_global_list then "❗ '#{word}' is in the global list, so it's already checked in every server."
  end
end

def badword_remove_reply(lists, server_id, word_text)
  error = bad_word_error(word_text)
  return "❗ #{error}" if error

  word = normalize_bad_word(word_text)
  case remove_server_bad_word(lists, server_id, word)
  when :removed then "✅ Removed '#{word}' from this server's list."
  when :in_global_list then "❗ '#{word}' is in the global list. Only the bot owner can change that list, in the web UI."
  when :not_listed then "❗ '#{word}' is not in this server's list."
  end
end

def badword_list_reply(lists, server_id)
  global_part = "📜 Global list (every server):\n#{numbered_word_list(global_bad_words(lists))}"
  server_part = "📜 This server's list:\n#{numbered_word_list(server_bad_words(lists, server_id))}"
  "#{global_part}\n\n#{server_part}"
end

# "1. a\n2. b", or "(empty)"
def numbered_word_list(words)
  return '(empty)' if words.empty?

  words.each_with_index.map { |word, index| "#{index + 1}. #{word}" }.join("\n")
end
