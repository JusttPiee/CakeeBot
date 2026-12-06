# The "Bad words" page: the global list (every server) and the picked server's list.
#
#   GET    /api/servers/:sid/badwords           both lists
#   POST   /api/servers/:sid/badwords           { "word": "..." } add to this server's list
#   DELETE /api/servers/:sid/badwords           { "word": "..." } remove from this server's list
#   POST   /api/servers/:sid/badwords/global    { "word": "..." } add to the global list
#   DELETE /api/servers/:sid/badwords/global    { "word": "..." } remove from the global list
#
# Every answer is { "global": [...], "server": [...] }: adding a global word also removes it from the
# server lists, so the page always shows both lists again. The word is sent in the body, not the address,
# because it can have accents and spaces. Changes work right away, without a restart.
require_relative '../../bad_words'

module BadwordRoutes
  def self.registered(app)
    app.helpers do
      def bad_word_lists
        context.bad_word_lists || default_bad_word_lists
      end

      # The word from the request body, or a 422 explaining what is wrong with it
      def bad_word!
        word = json_body["word"]
        word = "" unless word.is_a?(String)
        error = bad_word_error(word)
        halt json({ error: error }, 422) if error
        normalize_bad_word(word)
      end

      def both_bad_word_lists(server)
        { global: global_bad_words(bad_word_lists), server: server_bad_words(bad_word_lists, server.id) }
      end

      # Turns a result from bad_words.rb into an answer; :added / :removed answer with both lists
      def bad_word_answer(result, server, log_line)
        halt json({ error: web_bad_word_refusal(result) }, 404) if result == :not_listed
        halt json({ error: web_bad_word_refusal(result) }, 422) unless %i[added removed].include?(result)

        log log_line
        json(both_bad_word_lists(server))
      end
    end

    app.get '/api/servers/:sid/badwords' do
      json(both_bad_word_lists(server!))
    end

    app.post '/api/servers/:sid/badwords' do
      server = server!
      result = add_server_bad_word(bad_word_lists, server.id, bad_word!)
      bad_word_answer(result, server, web_server_bad_words_log(server))
    end

    app.delete '/api/servers/:sid/badwords' do
      server = server!
      result = remove_server_bad_word(bad_word_lists, server.id, bad_word!)
      bad_word_answer(result, server, web_server_bad_words_log(server))
    end

    app.post '/api/servers/:sid/badwords/global' do
      server = server!
      bad_word_answer(add_global_bad_word(bad_word_lists, bad_word!), server, "🚫 Global bad word list changed (web UI)")
    end

    app.delete '/api/servers/:sid/badwords/global' do
      server = server!
      bad_word_answer(remove_global_bad_word(bad_word_lists, bad_word!), server, "🚫 Global bad word list changed (web UI)")
    end
  end
end

# --- what each route does ---

# The word itself is left out of the log
def web_server_bad_words_log(server)
  "🚫 Bad word list changed in #{server.name} (web UI)"
end

def web_bad_word_refusal(result)
  case result
  when :already_listed then "That word is already in the list."
  when :in_global_list then "That word is in the global list, so it's already checked in every server."
  else "That word is not in the list."
  end
end
