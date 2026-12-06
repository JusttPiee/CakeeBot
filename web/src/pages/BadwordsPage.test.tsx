import { screen, waitFor } from "@testing-library/react";
import userEvent from "@testing-library/user-event";
import { afterEach, beforeEach, expect, it, vi } from "vitest";
import { addBadWord, listBadWords, removeBadWord } from "../api/badwords";
import { ApiError } from "../api/client";
import { renderWithApp } from "../test/render";
import { BadwordLists } from "./BadwordsPage";

vi.mock("../api/badwords");

beforeEach(() => {
  vi.mocked(listBadWords).mockResolvedValue({ global: ["ass"], server: ["rude"] });
});

afterEach(() => {
  vi.resetAllMocks();
});

it("shows both lists", async () => {
  renderWithApp(<BadwordLists serverId="111" />);

  expect(await screen.findByText("rude")).toBeInTheDocument();
  expect(screen.getByText("ass")).toBeInTheDocument();
  expect(screen.getByRole("heading", { name: "This server's list" })).toBeInTheDocument();
  expect(screen.getByRole("heading", { name: "Global list" })).toBeInTheDocument();
});

it("adds a word to the server list", async () => {
  vi.mocked(addBadWord).mockResolvedValue({ global: ["ass"], server: ["rude", "mean"] });
  renderWithApp(<BadwordLists serverId="111" />);
  const inputs = await screen.findAllByPlaceholderText("Word or phrase");

  await userEvent.type(inputs[0], "mean");
  await userEvent.click(screen.getAllByRole("button", { name: "Add" })[0]);

  expect(addBadWord).toHaveBeenCalledWith("111", "server", "mean");
  expect(await screen.findByText("mean")).toBeInTheDocument();
  expect(inputs[0]).toHaveValue("");
});

it("adds a global word with Enter", async () => {
  vi.mocked(addBadWord).mockResolvedValue({ global: ["ass", "x"], server: ["rude"] });
  renderWithApp(<BadwordLists serverId="111" />);
  const inputs = await screen.findAllByPlaceholderText("Word or phrase");

  await userEvent.type(inputs[1], "x{enter}");

  expect(addBadWord).toHaveBeenCalledWith("111", "global", "x");
});

it("removes a word", async () => {
  vi.mocked(removeBadWord).mockResolvedValue({ global: ["ass"], server: [] });
  renderWithApp(<BadwordLists serverId="111" />);

  await userEvent.click(await screen.findByRole("button", { name: "Remove rude" }));

  expect(removeBadWord).toHaveBeenCalledWith("111", "server", "rude");
  await waitFor(() => expect(screen.queryByText("rude")).not.toBeInTheDocument());
});

it("shows the bot's refusal", async () => {
  vi.mocked(addBadWord).mockRejectedValue(new ApiError(422, "That word is in the global list"));
  renderWithApp(<BadwordLists serverId="111" />);
  const inputs = await screen.findAllByPlaceholderText("Word or phrase");

  await userEvent.type(inputs[0], "ass{enter}");

  expect(await screen.findByText(/That word is in the global list/)).toBeInTheDocument();
});
