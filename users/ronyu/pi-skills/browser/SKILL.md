---
name: browser
description: Drive a real web browser with the agent-browser CLI - search the web, open pages, read them, click, fill forms, log in. The window is visible to the user, who solves CAPTCHAs and logins when asked. Use for anything that needs a live web page.
---

# Browsing with agent-browser

`agent-browser` drives a visible Brave window with its own profile, so cookies
and logins persist between sessions. The browser stays open between commands.

## Loop

1. `agent-browser open <url>`
2. Look at the page:
   - `agent-browser read` - the page as Markdown text. Best for reading articles, docs and search results.
   - `agent-browser snapshot -i -c` - only the interactive elements, each with a ref like `@e3`. Use before clicking or typing.
3. Act on refs from the latest snapshot:
   `click @e3`, `fill @e5 "text"`, `press Enter`, `select @e7 "Option"`, `check @e8`, `scroll down 800`
4. After anything that changes the page, snapshot again - old refs are stale.
5. `agent-browser close` when the task is done.

## Searching

Use Brave Search; it works with automation and `read` gives clean results:

    agent-browser open "https://search.brave.com/search?q=rust+async+traits"
    agent-browser read

Put `+` between words in the query. Google usually answers automation with a CAPTCHA, so use it only when the user asks for it.

## Useful extras

- `agent-browser get url` / `get title` - where you are.
- `agent-browser read --outline` - only the headings, for long pages; then `read --filter "<heading text>"`.
- `agent-browser snapshot -i -c -s "main"` - limit a snapshot to a CSS selector.
- `agent-browser find text "Sign in" click` - act without a snapshot.
- `agent-browser wait --text "Results"` / `wait @e4` / `wait 2000` - wait for slow pages.
- `agent-browser back`, `forward`, `reload`
- `agent-browser tab` lists tabs, `tab new <url>` opens one, `tab t2` switches.
- `agent-browser screenshot /tmp/page.png` - only when layout matters; text is cheaper.
- `agent-browser skills get core` - the full manual (long; read only the part you need).

## When a human is needed

Stop and hand over to the user when you see any of:

- a CAPTCHA: `Iframe "reCAPTCHA"`, `checkbox "I'm not a robot"`, hCaptcha, Cloudflare "Verify you are human", or text like "unusual traffic" or "are you a robot"
- a login, 2FA or payment page the user hasn't given you details for
- a cookie or consent dialog you can't dismiss

Then:

1. Don't click the CAPTCHA, try to solve it, or switch to another site to get around it.
2. Tell the user in one line what's on screen and what you need, e.g. "Google is showing a CAPTCHA in the browser window - please solve it and tell me when you're done."
3. End your turn and wait for the user's reply.
4. When the user replies, run `agent-browser snapshot -i -c` and continue from the page as it is now.

Never type passwords, card numbers or other secrets unless the user gave them to you for that page.
