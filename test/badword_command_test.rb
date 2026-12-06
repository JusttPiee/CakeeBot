require_relative "test_helper"
require_relative "../message_splitter"
require_relative "../badword_command"

# What !badword add / remove / list answers. They change this server's list only.
class BadwordCommandTest < Minitest::Test
  def setup
    dir = Dir.mktmpdir("cake-badwords")
    @lists = BadWordLists.new(File.join(dir, "badwords.txt"), File.join(dir, "badwords"))
  end

  def reply(action, text = "")
    badword_command_reply(@lists, "111", action, text)
  end

  def test_add_goes_to_the_server_list
    assert_equal "✅ Added 'rude' to this server's list.", reply("add", "Rude")
    assert_equal ["rude"], server_bad_words(@lists, "111")
    assert_empty global_bad_words(@lists)
    assert_equal "❗ 'rude' is already in this server's list.", reply("add", "rude")
  end

  def test_add_refuses_global_word
    add_global_bad_word(@lists, "ass")
    assert_equal "❗ 'ass' is in the global list, so it's already checked in every server.", reply("add", "ass")
  end

  def test_remove_from_the_server_list
    reply("add", "rude")
    assert_equal "✅ Removed 'rude' from this server's list.", reply("remove", "rude")
    assert_equal "❗ 'rude' is not in this server's list.", reply("remove", "rude")
  end

  def test_remove_refuses_global_word
    add_global_bad_word(@lists, "ass")
    assert_equal "❗ 'ass' is in the global list. Only the bot owner can change that list, in the web UI.",
                 reply("remove", "ass")
    assert_equal ["ass"], global_bad_words(@lists)
  end

  def test_add_refuses_empty_word
    assert_equal "❗ Please enter a word.", reply("add", "  ")
  end

  def test_list_shows_both_parts
    assert_equal "📜 Global list (every server):\n(empty)\n\n📜 This server's list:\n(empty)", reply("list")
    add_global_bad_word(@lists, "ass")
    reply("add", "rude")
    assert_equal "📜 Global list (every server):\n1. ass\n\n📜 This server's list:\n1. rude", reply("list")
  end

  def test_long_list_splits_under_discord_limit
    300.times { |i| add_global_bad_word(@lists, "word#{i.to_s.rjust(16, '0')}") }
    parts = split_message(reply("list"))
    assert_operator parts.length, :>, 1
    assert(parts.all? { |part| part.length <= 2000 })
  end

  def test_unknown_action
    assert_equal "❓ Invalid command 'zap'.", reply("zap")
  end
end
