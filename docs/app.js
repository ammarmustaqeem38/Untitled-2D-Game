const playButton = document.querySelector("#playButton");
const gameFrame = document.querySelector("#gameFrame");
const screenOverlay = document.querySelector("#screenOverlay");
const gameStatus = document.querySelector("#gameStatus");
const canEmbedGame = globalThis.crossOriginIsolated && typeof globalThis.SharedArrayBuffer === "function";

async function hasGameBuild(url) {
  try {
    const response = await fetch(url, { method: "HEAD", cache: "no-store" });
    return response.ok && response.headers.get("content-type")?.includes("text/html");
  } catch {
    return false;
  }
}

async function loadGame(event) {
  if (event.ctrlKey || event.metaKey || event.shiftKey || event.altKey) return;
  event.preventDefault();
  if (playButton.hasAttribute("aria-disabled")) return;

  const gameUrl = playButton.href;
  playButton.setAttribute("aria-disabled", "true");
  gameStatus.textContent = "Loading the game...";

  if (await hasGameBuild(gameUrl)) {
    gameFrame.src = gameUrl;
    screenOverlay.classList.add("is-hidden");
    gameFrame.focus();
    return;
  }

  playButton.removeAttribute("aria-disabled");
  gameStatus.textContent = "The game could not be loaded. Please try again in a moment.";
}

gameFrame.addEventListener("load", () => {
  if (gameFrame.hasAttribute("src")) {
    gameFrame.contentWindow.focus();
  }
});

if (canEmbedGame) {
  playButton.addEventListener("click", loadGame);
} else {
  gameStatus.textContent = "Play opens the game in a new tab.";
}
