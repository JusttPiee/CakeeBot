require_relative "test_helper"
require_relative "../data_paths"
require_relative "../bad_words"

# The two bad word lists (global + one per server) and the whole-word check
class BadWordsTest < Minitest::Test
  def setup
    dir = Dir.mktmpdir("cake-badwords")
    @lists = BadWordLists.new(File.join(dir, "badwords.txt"), File.join(dir, "badwords"))
  end

  def test_matches_whole_words_only
    refute contains_bad_word?("a nice class", ["ass"])
    assert contains_bad_word?("you ass!", ["ass"])
    refute contains_bad_word?("người ta ngủ rồi", ["ngu"])
    assert contains_bad_word?("Đồ NGU.", ["ngu"])
    assert contains_bad_word?("đồ   ngu", ["đồ ngu"])
  end

  def test_regex_characters_match_literally
    refute contains_bad_word?("axb", ["a.b"])
    assert contains_bad_word?("i love c++ a lot", ["c++"])
    assert contains_bad_word?("f*ck!", ["f*ck"])
  end

  def test_nfd_message_matches_nfc_word
    assert contains_bad_word?("đồ ngu".unicode_normalize(:nfd), ["đồ ngu"])
  end

  def test_refuses_bad_input
    assert_equal "Please enter a word.", bad_word_error("   ")
    assert_equal "A bad word can't contain a line break.", bad_word_error("a\nb")
    assert_equal "A bad word can be at most 100 characters.", bad_word_error("a" * 101)
    assert_nil bad_word_error("a" * 100)
  end

  def test_hand_edited_file_is_read_clean
    File.write(@lists.global_file, "Bad\r\n\r\nbad\n  Two   Words \n")
    assert_equal ["bad", "two words"], global_bad_words(@lists)
  end

  # Notepad can save with a BOM, or in the Windows codepage instead of UTF-8
  def test_file_with_bom_or_wrong_encoding_still_reads
    File.binwrite(@lists.global_file, "\xEF\xBB\xBFngu\r\nbad\n")
    assert_equal ["ngu", "bad"], global_bad_words(@lists)
    assert contains_bad_word?("đồ ngu", global_bad_words(@lists))
    File.binwrite(@lists.global_file, "caf\xE9\nrude\n")
    assert_includes global_bad_words(@lists), "rude"
  end

  # Windows refuses to replace a file someone is reading at that moment; the write tries again
  def test_write_retries_when_windows_blocks_the_rename
    calls = 0
    original = File.method(:rename)
    File.stub(:rename, lambda { |from, to|
      calls += 1
      raise Errno::EACCES, to if calls == 1

      original.call(from, to)
    }) do
      assert_equal :added, add_global_bad_word(@lists, "rude")
    end
    assert_equal ["rude"], global_bad_words(@lists)
  end

  def test_missing_server_file_is_empty_and_created_on_first_add
    assert_equal [], server_bad_words(@lists, "111")
    assert_equal :added, add_server_bad_word(@lists, "111", " Rude ")
    assert_equal ["rude"], server_bad_words(@lists, "111")
    assert_equal [], server_bad_words(@lists, "222")
  end

  def test_server_list_refuses_duplicates_and_global_words
    add_global_bad_word(@lists, "ass")
    assert_equal :in_global_list, add_server_bad_word(@lists, "111", "ASS")
    add_server_bad_word(@lists, "111", "rude")
    assert_equal :already_listed, add_server_bad_word(@lists, "111", "rude")
    assert_equal :in_global_list, remove_server_bad_word(@lists, "111", "ass")
    assert_equal :not_listed, remove_server_bad_word(@lists, "111", "nope")
    assert_equal :removed, remove_server_bad_word(@lists, "111", "rude")
  end

  def test_global_add_removes_word_from_server_lists
    add_server_bad_word(@lists, "111", "rude")
    add_server_bad_word(@lists, "222", "rude")
    assert_equal :added, add_global_bad_word(@lists, "rude")
    assert_equal [], server_bad_words(@lists, "111")
    assert_equal [], server_bad_words(@lists, "222")
    assert_equal :already_listed, add_global_bad_word(@lists, "rude")
    assert_equal :removed, remove_global_bad_word(@lists, "rude")
    assert_equal :not_listed, remove_global_bad_word(@lists, "rude")
  end

  def test_words_to_check_joins_both_lists
    add_global_bad_word(@lists, "ass")
    add_server_bad_word(@lists, "111", "rude")
    assert_equal ["ass", "rude"], words_to_check(@lists, "111")
    assert_equal ["ass"], words_to_check(@lists, nil)
  end

  def test_odd_server_id_never_becomes_a_path
    assert_raises(ArgumentError) { server_bad_words(@lists, "../x") }
  end
end
