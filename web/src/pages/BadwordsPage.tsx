import { useState } from "react";
import type { FormEvent } from "react";
import { addBadWord, listBadWords, removeBadWord } from "../api/badwords";
import type { BadWordLists, BadWordScope } from "../api/types";
import { EmptyState } from "../components/EmptyState";
import { LoadProblem } from "../components/LoadProblem";
import { useToast } from "../components/Toast";
import { useServer } from "../context/ServerContext";
import { useApi } from "../hooks/useApi";
import { useT } from "../i18n/LanguageContext";
import { errorMessage } from "../utils/errorMessage";
import styles from "./BadwordsPage.module.css";

/** The bad words page: the picked server's own list, and the global list every server checks. */
export function BadwordsPage() {
  const t = useT();
  const { server } = useServer();
  if (server === null) return <EmptyState text={t("server.none")} />;

  return (
    <>
      <h1>
        {t("badwords.title")} · {server.name}
      </h1>
      <p className="muted">{t("badwords.intro")}</p>
      <BadwordLists key={server.id} serverId={server.id} />
    </>
  );
}

/** Both lists of one server. After every change the page shows the lists the bot answered with. */
export function BadwordLists({ serverId }: { serverId: string }) {
  const t = useT();
  const toast = useToast();
  const loaded = useApi(() => listBadWords(serverId), [serverId]);
  // The lists from the bot's last answer to a change; null until something was changed
  const [changed, setChanged] = useState<BadWordLists | null>(null);

  if (loaded.error && !loaded.data) return <LoadProblem error={loaded.error} onRetry={loaded.reload} />;
  if (!loaded.data) return <p className="muted">{t("common.loading")}</p>;
  const lists = changed ?? loaded.data;

  // Returns true when the bot agreed, so the input box knows it can be emptied
  const change = async (send: () => Promise<BadWordLists>): Promise<boolean> => {
    try {
      setChanged(await send());
      return true;
    } catch (error) {
      toast(t("common.failed", { message: errorMessage(error) }), "error");
      return false;
    }
  };

  const section = (scope: BadWordScope) => (
    <WordListSection
      title={t(scope === "server" ? "badwords.server" : "badwords.global")}
      note={scope === "global" ? t("badwords.globalNote") : undefined}
      words={lists[scope]}
      onAdd={(word) => change(() => addBadWord(serverId, scope, word))}
      onRemove={(word) => void change(() => removeBadWord(serverId, scope, word))}
    />
  );

  return (
    <div className={styles.sections}>
      {section("server")}
      {section("global")}
    </div>
  );
}

interface WordListSectionProps {
  title: string;
  note?: string;
  words: string[];
  onAdd: (word: string) => Promise<boolean>;
  onRemove: (word: string) => void;
}

/** One list: a box to add a word (button or Enter), then every word with its Remove button. */
function WordListSection({ title, note, words, onAdd, onRemove }: WordListSectionProps) {
  const t = useT();
  const [draft, setDraft] = useState("");
  const [busy, setBusy] = useState(false);

  const submit = async (event: FormEvent) => {
    event.preventDefault(); // a form would reload the page otherwise
    if (draft.trim() === "") return;
    setBusy(true);
    if (await onAdd(draft)) setDraft("");
    setBusy(false);
  };

  return (
    <section className={styles.section}>
      <h2>{title}</h2>
      {note && <p className="help">{note}</p>}

      <form className={styles.addRow} onSubmit={(event) => void submit(event)}>
        <input
          value={draft}
          onChange={(event) => setDraft(event.target.value)}
          placeholder={t("badwords.placeholder")}
          maxLength={100}
        />
        <button type="submit" className="primary" disabled={busy}>
          {t("badwords.add")}
        </button>
      </form>

      {words.length === 0 && <p className="muted">{t("badwords.empty")}</p>}
      <ul className={styles.list}>
        {words.map((word) => (
          <li key={word} className={styles.word}>
            <span className={styles.text}>{word}</span>
            <button type="button" className="link" onClick={() => onRemove(word)} aria-label={t("badwords.remove", { word })}>
              {t("common.delete")}
            </button>
          </li>
        ))}
      </ul>
    </section>
  );
}
