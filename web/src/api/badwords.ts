import { apiRequest } from "./client";
import type { BadWordLists, BadWordScope } from "./types";

// Every call answers with both lists: adding a global word also takes it out of the server's list.

/** The global list and this server's list. */
export function listBadWords(serverId: string): Promise<BadWordLists> {
  return apiRequest<BadWordLists>("GET", `/api/servers/${serverId}/badwords`);
}

/** Add a word to this server's list ("server") or to the list every server checks ("global"). */
export function addBadWord(serverId: string, scope: BadWordScope, word: string): Promise<BadWordLists> {
  return apiRequest<BadWordLists>("POST", badWordsPath(serverId, scope), { word });
}

export function removeBadWord(serverId: string, scope: BadWordScope, word: string): Promise<BadWordLists> {
  return apiRequest<BadWordLists>("DELETE", badWordsPath(serverId, scope), { word });
}

// The word goes in the body, not the address: it can have accents and spaces
function badWordsPath(serverId: string, scope: BadWordScope): string {
  const base = `/api/servers/${serverId}/badwords`;
  return scope === "global" ? `${base}/global` : base;
}
