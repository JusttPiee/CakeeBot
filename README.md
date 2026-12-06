# Cakee Discord Bot

A multifunctional Discord bot written in Ruby. It can:

- 🧠 **Chat with AI** (OpenAI) in a channel you choose
- 🧹 **Filter profanity** with a word list that admins manage
- 🎵 **Play music** from YouTube, SoundCloud and Spotify in a voice channel
- 🎮 **Play a word chain game** in English

---

## Commands

| Command | Who | What it does |
|---|---|---|
| `!help` | Everyone | Shows the command list, one category per page (pick one in the menu, or type e.g. `!help music`) |
| `!ping` | Everyone | Checks that the bot is online |
| `!invite` | Everyone | Sends a link to add the bot to another server |
| `!wordchain` | Everyone | Starts a word chain game |
| `!wordstop` | Everyone | Stops the word chain game |
| `!play <link or name>` | Everyone | Plays music in your voice channel, or adds it to the queue |
| `!volume [0-100]` | Everyone in the voice channel | Sets the music volume right away (shows it when no number is given) |
| `!pause` / `!resume` | Everyone in the voice channel | Pauses or resumes the music |
| `!skip` | Everyone in the voice channel | Skips the current song |
| `!skipplaylist` | Everyone in the voice channel | Skips the rest of the current playlist |
| `!queue` | Everyone in the voice channel | Shows the songs waiting |
| `!clearqueue` | Everyone in the voice channel | Removes the waiting songs |
| `!stop` | Everyone in the voice channel (admins from anywhere) | Stops the music and leaves the voice channel |
| `!badword add <word>` | Admins | Adds a word to this server's bad words list (the global list is edited in the web UI) |
| `!badword remove <word>` | Admins | Removes a word from this server's list |
| `!badword list` | Admins | Shows the global list and this server's list |
| `!clear <amount>` | Admins | Deletes the newest messages in the channel (max 100) |
| `!clear @user <amount>` | Admins | Deletes that person's newest messages, looking back through the last 500 |
| `!neuronactivate` | Admins | Turns on AI chat in the current channel |
| `!neurondeactivate` | Admins | Turns off AI chat |
| `!buildmemory` | Admins | Reads old messages in every channel and builds a personality note for each person |
| `!silent <question>` | Everyone | Asks the bot privately: the message is deleted and the answer comes in your DMs |
| `!forgetme` | Everyone | Shows what the bot remembers about you; `!forgetme confirm` deletes all of it in that server |

**Word chain rules:** each word must be a real English word, can't be reused, and must start with the last letter of the previous word. The same person can't go twice in a row. After 3 wrong attempts, the game ends and the last player with a valid word wins.

**Music:** `!play` takes a YouTube, SoundCloud or Spotify link (a song or a playlist) or just a song name, and plays it in the voice channel you are in. Cake shows a panel with buttons (pause, skip, skip playlist, queue, clear queue, volume down / up, loop, shuffle) and leaves when the queue ends for a while, or when everyone else leaves the channel. To use it you need:

1. **yt-dlp** and **ffmpeg** installed and on your PATH, plus **Node.js**. Keep yt-dlp updated (`yt-dlp -U`): YouTube changes often, and an old yt-dlp is the usual reason songs stop playing.
2. The music part installed once: `cd music && npm install`.
3. The bot needs the *Connect* and *Speak* permissions (the invite link asks for them; if the bot is already in your server, give its role those permissions).

If something is missing, the terminal says so when the bot starts (`🎵 Music off: missing ...`) and the rest of the bot works as usual. Spotify works without a key, but it reads Spotify's public page, so it may break when Spotify changes that page, and it only reads about the first 50 songs of a playlist. Turn music off with `MUSIC_ENABLED` in the web UI settings; `MUSIC_DEFAULT_VOLUME` (default 50%) is where the volume starts each time Cake joins voice.

**AI chat:** once an admin runs `!neuronactivate`, every message in that channel (except commands) gets an AI reply. The bot knows who is speaking (by nickname and user ID) and remembers the last 45 messages of the conversation (up to about 5,000 tokens), so API costs stay low. When AI mode is turned on, and again when the bot starts, it reads the last 45 messages in the channel so it knows what people were talking about, even after a restart. Replies longer than Discord's 2000-character limit are split into several messages. AI chat can be on in several channels at once, and each channel has its own memory.

**Mentions:** in any channel, `@Cake` or a reply to one of Cake's messages gets an AI answer. Each time, Cake reads that channel's last 45 messages as context.

**Asking Cake in plain words:** in an AI channel or with a mention you can just say what you want instead of typing a command, e.g. "what can you do?", "play lạc trôi", "skip", "turn it down", "delete the last 20 messages". Cake shows the `!help` page, controls the music, or clears messages for you, with the same rules as the typed commands: music needs you in Cake's voice channel, clearing is admins only. Cake never deletes anything straight away: it posts a confirm message with **Delete** / **Cancel** buttons that only you can press, and the buttons expire after 60 seconds. These exchanges stay out of Cake's long-term memory, so they don't fill up channel summaries or personality notes. They don't work in `!silent`.

**Thinking line and custom emojis:** while the AI works, Cake replies "🤔 Thinking..." and then edits that same message into the answer, so nothing is deleted. Cake can also use your own custom emojis in its replies, picking ones that fit the mood. To set this up:

1. Open the [Discord Developer Portal](https://discord.com/developers/applications), choose your bot's application and go to **Emojis**. Upload the emojis you want Cake to use (PNG, or GIF for animated ones). These are the *bot's own* emojis: they work in every server and in DMs without extra permissions.
2. Give them names that say what they mean (`happy_cat`, `angry`, `crying`). Cake also looks at each new emoji once and writes a short description of the feeling it shows, so names like `furina` still work.
3. Optional: upload an emoji named `thinking` (or set `THINKING_EMOJI` in `.env` to another emoji name) to replace the 🤔 in the Thinking line.

Cake reads the emoji list when it starts and again every 30 minutes, so new uploads work without a restart. **If your bot has no emojis, nothing breaks:** Cake simply answers without custom emojis, and the Thinking line uses 🤔. On the web UI's Config page, `EMOJI_FAVOURITES` (default 10) sets how many of Cake's most-used emojis are always listed for the AI, and `EMOJI_SUGGESTIONS` (default 5) sets how many fitting emojis are picked for each message. Setting both to 0 stops listing emojis in the prompt, but Cake can still look them up with its `find_emoji` tool; to fully turn custom emojis off, remove them from the Developer Portal.

**Checking old messages:** when someone says what another person said earlier, Cake can read back through the last 500 messages of the current channel (`search_channel_history`) and quote the real message with a link. For older things it jumps straight to a date, even years back ("what did Pie say in March 2022?"), or to the very first messages of the channel. It never reads other channels this way, and it saves nothing.

**`!buildmemory`:** reads the last 2,000 messages of every text channel the bot can see, and asks the AI for a personality note about each of the 50 most active people (one request per person, using only that person's own messages). People with fewer than 5 messages, and people who used `!forgetme` or asked Cake to remove their personality note, are skipped. It runs in the background and posts a report when it's done.

**`!clear`:** the bot needs the *Manage Messages* permission (the invite link asks for it; if the bot is already in your server, give its role that permission). Discord doesn't allow deleting messages older than 14 days in bulk, so those are skipped and the report says how many. The report disappears after a few seconds.

**`!silent`:** works in any channel. The bot reads the channel's recent messages as context (like a mention), deletes your message right away, and sends the answer to your DMs. Nothing is added to the channel's chat history. It needs *Manage Messages* to delete the question, and you need DMs from server members turned on. Replying in DMs doesn't continue the chat yet.

**`!forgetme`:** removes everything Cake remembers about you in that server: your note, what you asked it to remember, and notes from or about you. After that Cake won't write a new personality note about you, unless you ask it to. Channel summaries and events are kept.

---

## Setup

### 1. Install Ruby

- **Ruby 3.3.7 or newer.** On Windows, use [RubyInstaller](https://rubyinstaller.org/) (the "with Devkit" version).
- **Bundler**, which usually comes with Ruby. If it's missing, run `gem install bundler`.

Check that both work:

```bash
ruby -v
bundle -v
```

### 2. Create your Discord bot

1. Go to the [Discord Developer Portal](https://discord.com/developers/applications) and click **New Application**.
2. Open the **Bot** tab:
   - Click **Reset Token** and copy the token. You'll paste it in step 5. **Keep it secret.**
   - Under **Privileged Gateway Intents**, turn on all three: **Presence Intent**, **Server Members Intent** and **Message Content Intent**. Then click **Save Changes**.

> ⚠️ If you skip the intents, the bot won't connect, or it won't be able to read messages, so the filter, game and AI won't work.

### 3. Get an OpenAI API key

Create a key at [platform.openai.com/api-keys](https://platform.openai.com/api-keys). AI chat uses the `gpt-6-luna` model by default (change it with `OPENAI_MODEL` in `.env`), which is cheap but **not free**: you need credit on your OpenAI account.

### 4. Download the code and install dependencies

```bash
git clone https://github.com/JusttPiee/CakeeBot.git
cd CakeeBot
bundle install
```

(Or on GitHub, click **Code → Download ZIP** and unzip it.)

On Windows you can skip `bundle install`: `start.bat` installs anything missing for you.

### 5. Run the bot

On Windows, double-click **`start.bat`**. On any system, you can also run:

```bash
bundle exec ruby cakee.rb
```

**The first time**, the bot creates `.env` from `.env.example` and asks for your keys in the terminal:

```
📄 No .env found, created one from .env.example
Paste your Discord bot token (input is hidden):
✅ Saved DISCORD_BOT_TOKEN to .env
⏳ Checking DISCORD_BOT_TOKEN with Discord...
✅ Discord accepted DISCORD_BOT_TOKEN
Paste your OpenAI API key (input is hidden):
✅ Saved OPENAI_API_KEY to .env
🧠 AI model: gpt-6-luna (default)
⏳ Checking OPENAI_API_KEY with OpenAI...
✅ OpenAI accepted OPENAI_API_KEY
⏳ Connecting to Discord...
🤖 Cake is alive! Logged in as Cakee#1234 in 1 server(s)
```

(Each line also starts with a timestamp.) While you paste, nothing shows on screen. That's normal: it hides the keys. After that, the bot starts with no questions. If a key is wrong, the bot stops right away and tells you which one.

### 6. Add the bot to your server

Type `!invite` in any channel the bot can already see, or build the link yourself:

```
https://discord.com/oauth2/authorize?client_id=YOUR_APPLICATION_ID&scope=bot&permissions=84992
```

`YOUR_APPLICATION_ID` is on the **General Information** page of your app in the Developer Portal. The link asks only for what the bot needs: View Channels, Send Messages, Embed Links and Read Message History.

Then type `!help` in your server to get started. 🎉

---

## Docker

Runs Cake on a server without installing Ruby, Node, ffmpeg or yt-dlp. The server needs Docker with **Linux containers on x64** (`docker info --format '{{.OSType}}/{{.Architecture}}'` says `linux/x86_64`) and **Compose v2** (`docker compose version`).

**1. Make a folder with three things:**

```
cake/
├── compose.yaml   from this repository
├── .env           a filled-in copy of .env.example
└── data/          everything Cake remembers
```

```bash
mkdir -p cake/data && cd cake
curl -O https://raw.githubusercontent.com/JusttPiee/CakeeBot/main/compose.yaml
curl -o .env https://raw.githubusercontent.com/JusttPiee/CakeeBot/main/.env.example
chmod 600 .env && chmod 700 data   # only your user may read the keys and the memory
```

Make `data/` yourself, before the first start. Fill in `DISCORD_BOT_TOKEN` and `OPENAI_API_KEY` in `.env`: the container never asks for keys. If `id -u` and `id -g` are not `1000`, add `CAKE_UID=` and `CAKE_GID=` with your numbers to `.env`, or Cake can't write to `data/`.

**2. Start it:**

```bash
docker compose pull
docker compose up -d
docker compose logs -f    # Ctrl+C only leaves the log
```

It starts again by itself after a crash or a reboot. If a key is wrong, it keeps trying; the log says why.

| To... | Do this |
|---|---|
| Update Cake | `docker compose pull`, then `docker compose up -d` |
| Change a key | Edit `.env`, then `docker compose up -d` (`restart` keeps the old value) |
| Restart | `docker compose restart`, or Restart in the web UI |
| Stop | `docker compose down` (`data/` stays) |
| Get the newest yt-dlp | On GitHub: Actions > Docker > Run workflow. Then update Cake |
| Go back to an old version | In `compose.yaml`, replace `latest` with the full commit id, then update |
| Back up | Stop Cake, copy `data/`, start it again |

**Moving from a PC:** stop the bot on the PC first, and don't start it again with the same token: two bots would both answer. Copy these into `data/` **once**, before the first start: `memory/`, `logs/`, `settings.json`, `ai_config.txt`, `badwords.txt`, `badwords/`, and `prompts/personality.txt` as `data/personality.txt`. Copying them again later would overwrite what Cake learned on the server. The files must belong to the user from step 1.

**Web UI:** only the server itself can open it. From your own computer, open a tunnel and keep it running, with the same port on both sides:

```bash
ssh -L 4567:localhost:4567 user@server
```

Then open the link with the token that is in `docker compose logs`.

**Good to know:** anyone with root or Docker access on the server can read the keys and the memory. YouTube blocks many server addresses; then music fails while the rest keeps working. To build the image yourself, clone the repository and run `docker compose build`.

---

## Configuration

All settings live in `.env`, which the bot creates from `.env.example` on the first run. Every setting is listed there with an explanation: edit `.env` and restart the bot to change one. Don't edit `.env.example`; the bot doesn't read it after the first run.

You can also set them as normal environment variables, which is handy on servers or with Docker. A system environment variable **wins over `.env`**; the bot prints a warning when that happens.

| Variable | Required | Description |
|---|---|---|
| `DISCORD_BOT_TOKEN` | Yes | Your Discord bot token |
| `OPENAI_API_KEY` | Yes | Your OpenAI API key |
| `OPENAI_MODEL` | No | OpenAI model for AI chat. Default: `gpt-6-luna` |
| `OPENAI_TEMPERATURE` | No | Reply randomness (e.g. `0.7`). Leave empty if your model only supports the default |
| `DISCORD_INVITE_URL` | No | A custom link for `!invite`. If empty, the bot builds one automatically |
| `TAVILY_API_KEY` | No | Lets the AI search the web ([tavily.com](https://tavily.com), free plan ~1,000 searches/month). If empty, web search is off |
| `THINKING_EMOJI` | No | Name of one of the bot's own emojis to show in the "Thinking..." line. Default: `thinking`; if the bot has no emoji with that name, 🤔 is used |
| `WEB_UI_HOST` | No | Leave empty. In Docker, `compose.yaml` sets it |
| `TZ` | No | Docker only: the time zone. Default: `Australia/Melbourne` |
| `CAKE_UID`, `CAKE_GID` | No | Docker only: the user that owns `data/`. Default: `1000` |

To change a key, edit it in `.env`, or clear its value (leave `KEY=` empty) and the bot will ask again on the next run.

**Personalize (optional):** you can edit the embeds (titles, colors, footers) in `cakee.rb`. Or leave them as they are, and I get credited haha.

### Files the bot uses

| File | Purpose |
|---|---|
| `.env` | Your secret keys. **Never share or commit this file**; it's already in `.gitignore` |
| `badwords.txt` | The global bad words list (checked in every server), one word or phrase per line. Edit it by hand or in the web UI |
| `badwords/` | One bad words list per server (`<server id>.txt`), same format. Edit it with `!badword` or in the web UI |
| `ai_config.txt` | Created automatically. Remembers which channel has AI chat on |
| `memory/emoji_notes.json` | Created automatically. A short description and a use count for each of the bot's emojis. Delete it to have the descriptions made again |
| `prompts/personality.txt` | Created automatically from `personality.default.txt` and not tracked by git. The AI's identity and tone. Edit freely; `{bot_name}` becomes your bot's name. Changes apply on the next message |
| `prompts/capabilities.txt` | The commands and abilities the AI knows about. Update it when you add a command. Restart the bot to apply changes |
| `prompts/chat_rules.txt` | Technical rules the code depends on, like the message format. Restart the bot to apply changes |
| `prompts/memory_rules.txt` | When and how the AI saves, changes and removes memories. Restart the bot to apply changes |
| `prompts/compaction.txt` | Instructions for summarizing old messages into long-term memory. Restart the bot to apply changes |
| `prompts/tidy_memory.txt` | Instructions for merging overlapping memories and spotting conflicts. Restart the bot to apply changes |
| `prompts/build_memory.txt` | Instructions for `!buildmemory` personality notes. Restart the bot to apply changes |
| `prompts/open_question.txt` | What the AI does when someone answers a question about their memory. Restart the bot to apply changes |

### Terminal commands

Type these in the terminal where the bot is running:

| Command | What it does |
|---|---|
| `/restart` | Restarts the bot, reloading the code and prompts. It only starts again by itself if you launched it with `start.bat`. In Docker, use Restart in the web UI or `docker compose restart` |

### Running tests

The tests don't connect to Discord or OpenAI, so they're free and take about a second:

```bash
bundle exec ruby test/run_all.rb
```

---

## Web UI

Cake has a small admin page that runs on your own computer. It shows and edits what Cake remembers,
switches AI channels on and off, changes settings, and shows the logs. Only this computer can open it.

**First time (and after the web UI's code changes), build the page once:**

```
cd web
npm install
npm run build
```

This needs [Node.js](https://nodejs.org/). Then start the bot as usual. Once it is connected, the terminal prints:

```
🌐 Web UI: http://localhost:4567
   First time in this browser? Open: http://localhost:4567/?token=...
```

Open the link with the token once. The browser remembers it, so afterwards `http://localhost:4567` is enough.

- **Memory**: people's notes, general notes, events and channel summaries. Changes are saved to `memory/` right away.
- **AI channels**: one switch per channel. It works at once and posts nothing in the channel.
- **Config**: the limits from `config.rb`. Changes go to `settings.json` and take effect after a restart.
- **Logs**: the live log, with filters, plus buttons for Restart and `!buildmemory`.

Settings in `.env`: `WEB_UI=off` turns the web UI off, `WEB_UI_PORT` changes the port, and `WEB_UI_TOKEN`
is the secret the bot creates by itself (delete its value to get a new one).

The code is in `web_api/` (the API, Ruby) and `web/` (the page, React). See `web/README.md`.

## Troubleshooting

| Problem | Fix |
|---|---|
| `bundle: command not found` / `Bundler not found` | Run `gem install bundler` |
| `cannot load such file -- discordrb` | Gems aren't installed. Run `bundle install`, or start the bot with `start.bat` |
| The bot is online but ignores messages | Turn on **Message Content Intent** (step 2) and restart the bot |
| The bot closes right away with an intents/connection error | Turn on all three privileged intents (step 2) |
| `Missing DISCORD_BOT_TOKEN` (no prompt shown) | The bot isn't running in an interactive terminal. Set the variable or create `.env` by hand |
| `Discord rejected DISCORD_BOT_TOKEN` | The token is wrong or was reset. Fix it in `.env`, or clear its value and run the bot again |
| `OpenAI rejected OPENAI_API_KEY` | The key is wrong (OpenAI keys start with `sk-`). Fix it in `.env`, or clear its value and run the bot again |
| You fixed `.env` but the bot still uses the old key | A system environment variable is overriding `.env` (the bot warns about this). Remove the variable and open a new terminal |
| AI says "My AI brain is unavailable" | Check the terminal. `model_not_found` means OpenAI retired the model: set a newer one in `OPENAI_MODEL` ([list of retired models](https://platform.openai.com/docs/deprecations)). Otherwise check your account credit |
| `!help` or `!invite` shows nothing | The bot needs the **Embed Links** permission in that channel |

---

## Security

- **Never** put your token or API key in the code or post them anywhere. If one leaks, reset it right away in the Discord Developer Portal or on the OpenAI dashboard.
- `.env` is git-ignored, so it won't be uploaded. It also won't follow you to another computer: on a new machine, the bot will ask for your keys again on the first run.

---

## License

MIT License (see the [LICENSE](LICENSE) file).
