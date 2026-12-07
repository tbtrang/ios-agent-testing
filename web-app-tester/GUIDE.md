# Step-by-step guide: smoke test a website in Chrome

For first-time users. Follow the steps in order; the first time takes about 15 minutes. After that you only need **Step 5**.

The examples use `https://staging.shop.vn`; replace it with your own URL.

---

## Step 0: What you need

- A **Mac** (Linux works too).
- **Claude Code**, either the **Claude desktop app** (Code tab) or the `claude` command in Terminal. Check the Terminal one: type `claude --version`. If you see `command not found`, use the desktop app (see Step 4) or install the CLI from https://code.claude.com/docs.
- The **URL** of the site to test, and whether it is staging/dev or production.

## Step 1: Install Node.js and Google Chrome

In Terminal:

```bash
node --version
```

- You see something like `v22.x.x` → already installed, go to the next step.
- You see `command not found` → download the **LTS** installer from https://nodejs.org, open the `.pkg`, click Continue → Install, enter your Mac password. Close and reopen Terminal, then run the command again to check.

**Google Chrome**: if it is not installed, get it from https://www.google.com/chrome.

## Step 2: Download the skills

```bash
cd ~
git clone https://github.com/tbtrang/ios-agent-testing.git ios-agent-testing
```

Already downloaded before? Update it:

```bash
cd ~/ios-agent-testing && git pull
```

## Step 3: Install the skill into Claude Code

```bash
bash ~/ios-agent-testing/web-app-tester/install.sh
```

Done when you see `Đã cài skill vào ...` ("skill installed at ..."). If it says the skill is already installed, run it again with `--update` at the end.

To push results to BrowserStack, also install:

```bash
bash ~/ios-agent-testing/browserstack-test-report/install.sh
```

## Step 4: Create the workspace and connect Chrome (first time only)

In Terminal, create the workspace:

```bash
bash ~/.claude/skills/web-app-tester/scripts/init-workspace.sh
```

Then open Claude Code **in the folder `~/web-tests`**, in one of two ways:

- **Claude desktop app**: open the **Code** tab, start a new session, and choose the folder `web-tests` in your home folder. (In the folder picker, press ⌘ + Shift + G and type `~/web-tests`.)
- **Terminal** (only if `claude --version` works): `cd ~/web-tests && claude`

If it asks whether to use the MCP server **`playwright`**, choose **Yes / Use this server**. Check: type `/mcp` in Claude Code; `playwright` should show as **connected**.

> From now on, always start Claude Code **in the `~/web-tests` folder** for web testing.

## Step 5: Run the smoke test

In Claude Code, type:

```
/web-app-tester https://staging.shop.vn
```

The skill will:

1. Check Node.js and Chrome.
2. Create a config for the site (the app name comes from the domain, e.g. `staging-shop-vn`) and tell you which environment it guessed.
3. **If it is production**: ask you to confirm. Reply "yes" to run.
4. Open a Chrome window and drive it. **Don't close this window, and don't click, scroll or type in it** while the test runs (except when the skill asks you to sign in). You and the agent share the same window: one click from you, such as accepting cookies, changes what the agent sees and can make the report wrong.
5. Run 4 smoke tests:

   | TC | Checks |
   |----|--------|
   | TC-001 | Home page loads, no blank page, layout not broken |
   | TC-002 | No JavaScript errors, no 4xx/5xx requests to the site |
   | TC-003 | Opens up to 3 main menu links; Back button works |
   | TC-004 | Phone-size layout: no horizontal scroll, menu opens |

6. Finish with a PASS/FAIL/BLOCKED summary and the report path.

Claude Code may ask permission to run commands (`bash ...`) or browser tools: choose **Yes** (or "Yes, and don't ask again" for next time).

**Site needs a login?** When the skill stops at a login page, **sign in yourself** in that Chrome window, then type "done" in Claude Code. Never send your password in the chat. Chrome remembers the session for next time.

The skill's messages and reports are in Vietnamese. To get them in English, just tell Claude, e.g. "reply and write the report in English".

## Step 6: Read the results

```bash
open ~/web-tests/reports/
```

Open the folder named after the site, then the folder for the run time. Inside:

- `report.md`: result table per test case.
- `bugs.md`: bug descriptions (only when something failed).
- Screenshots `TC-001_step3.png`...: **look at them before reporting a bug**, the AI can be wrong.

## Step 7 (optional): Push results to BrowserStack

```
/browserstack-test-report staging-shop-vn
```

The skill helps you create the BrowserStack credentials file, pick a project, and does a dry run before sending anything.

---

## Next time

Open Claude Code in `~/web-tests` (desktop app Code tab, or `cd ~/web-tests && claude`), then:

```
/web-app-tester staging-shop-vn            # rerun all tests for a site you already set up
/web-app-tester staging-shop-vn TC-002     # run one test case
/web-app-tester https://another-site.com   # test a new site
```

## Add your own test cases

Easiest: ask Claude, e.g. "write a test case for product search on staging-shop-vn". Or create a file in `~/web-tests/apps/<app-name>/test-cases/`, e.g. `TC-005-search.md`. Keep the Vietnamese field names (`Mức ưu tiên` = priority, `Điều kiện trước` = precondition) so BrowserStack can read them; the steps can be in English:

```markdown
# TC-005: Product search
- Mức ưu tiên: High
- Điều kiện trước: on the home page

| Bước | Thao tác | Kết quả mong đợi |
|------|----------|------------------|
| 1 | Type "shirt" in the search box, press Enter | A result list containing "shirt" appears |
```

Write what you know about the site (cookie banner, known errors, things not to click) in `~/web-tests/apps/<app-name>/notes.md` so future runs are more accurate.

## Troubleshooting

| Problem | Fix |
|---------|-----|
| `/web-app-tester` is not found | Step 3 not done, or you didn't start a new Claude Code session after installing |
| `claude: command not found` in Terminal | The CLI isn't installed. Use the Claude desktop app's Code tab with folder `~/web-tests` instead |
| Claude says there are no Playwright tools | Claude Code wasn't started in `~/web-tests`, or the `playwright` server wasn't approved. Redo Step 4 and check with `/mcp` |
| `[THIẾU] Node.js` or `[THIẾU] Google Chrome` (missing) | Redo Step 1, then close and reopen Terminal |
| `CẢNH BÁO: không kết nối được ...` (cannot connect) | The site needs VPN or an internal network: turn on VPN and run again |
| Chrome doesn't open / profile is in use | Close Chrome windows left by a previous test run, then run again |
| Result is BLOCKED | Usually a login, captcha, or a step waiting for your confirmation. Read the note in `report.md` |

## Stay safe

- Never put passwords in the chat, in the URL, or in any file.
- `~/web-tests/.browser-profile` holds your login sessions: **don't share it**.
- Screenshots may contain personal data if you were signed in: don't send them outside.
