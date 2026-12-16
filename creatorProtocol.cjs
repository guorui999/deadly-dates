const { protocol, net } = require("electron");
const path = require("node:path");
const { pathToFileURL } = require("node:url");
protocol.registerSchemesAsPrivileged([
  {
    scheme: "deadly",
    privileges: {
      standard: true,
      secure: true,
      supportFetchAPI: true,
      corsEnabled: true,
    },
  },
]);
module.exports = function loadCreator(win) {
  const root = path.join(__dirname, "build", "web-desktop");
  protocol.handle("deadly", (request) => {
    const url = new URL(request.url);
    if (url.host !== "game")
      return new Response("Unknown host", { status: 403 });
    const filename = path.resolve(root, "." + decodeURIComponent(url.pathname));
    if (!filename.startsWith(root + path.sep))
      return new Response("Access denied", { status: 403 });
    return net.fetch(pathToFileURL(filename).toString());
  });
  return win.loadURL("deadly://game/index.html");
};
