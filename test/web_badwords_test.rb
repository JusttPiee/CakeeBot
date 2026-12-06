require_relative "web_test_helper"

# The Badwords page's API: the global list and the picked server's list
class WebBadwordsTest < WebApiTest
  def setup
    super
    dir = Dir.mktmpdir("cake-badwords")
    @lists = BadWordLists.new(File.join(dir, "badwords.txt"), File.join(dir, "badwords"))
    @context.bad_word_lists = @lists
  end

  def test_lists_both
    add_global_bad_word(@lists, "ass")
    api :get, "/api/servers/111/badwords"
    assert_equal({ "global" => ["ass"], "server" => [] }, json)
  end

  def test_adds_and_removes_server_word
    api :post, "/api/servers/111/badwords", { word: "Rude" }
    assert_equal({ "global" => [], "server" => ["rude"] }, json)
    api :delete, "/api/servers/111/badwords", { word: "rude" }
    assert_equal({ "global" => [], "server" => [] }, json)
    assert_equal 2, LOGS.count { |line| line.include?("Test Server (web UI)") }
  end

  def test_refuses_global_word_in_server_list
    add_global_bad_word(@lists, "ass")
    api :post, "/api/servers/111/badwords", { word: "ass" }
    assert_equal 422, last_response.status
    assert_includes json["error"], "global"
    api :post, "/api/servers/111/badwords/global", { word: "ass" }
    assert_equal 422, last_response.status
  end

  def test_global_add_clears_it_from_server_list
    add_server_bad_word(@lists, "111", "rude")
    api :post, "/api/servers/111/badwords/global", { word: "rude" }
    assert_equal({ "global" => ["rude"], "server" => [] }, json)
    api :delete, "/api/servers/111/badwords/global", { word: "rude" }
    assert_equal({ "global" => [], "server" => [] }, json)
  end

  def test_unknown_server_and_bad_input
    api :get, "/api/servers/999/badwords"
    assert_equal 404, last_response.status
    api :post, "/api/servers/111/badwords", { word: 5 }
    assert_equal 422, last_response.status
    assert_equal "Please enter a word.", json["error"]
    api :post, "/api/servers/111/badwords", { word: "a\nb" }
    assert_equal 422, last_response.status
    api :delete, "/api/servers/111/badwords", { word: "missing" }
    assert_equal 404, last_response.status
    api :delete, "/api/servers/111/badwords/global", { word: "missing" }
    assert_equal 404, last_response.status
  end
end
