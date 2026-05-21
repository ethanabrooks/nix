module.exports = {
  defaultBrowser: "Google Chrome",
  handlers: [
    { match: "claude.ai/*", browser: "com.anthropic.claudefordesktop" },
    { match: "*.slack.com/*", browser: "Slack" },
    { match: "notion.so/*", browser: "Notion" },
    { match: "*.notion.so/*", browser: "Notion" },
  ],
};
