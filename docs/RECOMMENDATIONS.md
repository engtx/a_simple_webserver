# Cynote Website — Design & Implementation Recommendations

This document summarizes recommended improvements to the Cynote website (in `src/`, excluding `src/apps/`): design, programming practices, critical concerns, user-flow standards, and the easiest path to modernize.

---

## 1. Design Improvements (UX / UI)

| Area | Current | Recommendation |
|------|--------|----------------|
| **Loading & feedback** | Little or no loading indicators; errors often use `alert()`. | Add loading spinners/skeletons during API calls; replace `alert()` with inline toasts or banner messages so the user isn’t blocked and can correct errors in context. |
| **Form validation** | Client-side validation is minimal; server errors shown only after submit. | Validate on blur and on submit; show field-level errors; display API error messages (e.g. `jsonthing["comment"]`) next to the form or in a dedicated error area. |
| **Accessibility** | Some labels, ARIA, and keyboard flow could be improved. | Use proper `label`/`for`, `aria-live` for dynamic messages, focus management after dialogs, and ensure all actions are keyboard-accessible. |
| **Responsiveness** | Layout uses Masonry and some fixed widths. | Confirm breakpoints and touch targets on small screens; consider a single-column note list on mobile and larger tap areas for note actions. |
| **Progressive enhancement** | Core flows depend on JavaScript. | Where possible, keep basic navigation and content usable without JS (e.g. direct links to note/edit pages); use JS to enhance, not as the only path. |

---

## 2. Programming Practices — What’s Good vs. What to Improve

### Good practices in place

- **Separation of API calls** into a single client (`cynoteIF.js` with `queryAPI` / `postAPI`) keeps fetch logic in one place.
- **JWT in header** for authenticated requests is a standard approach.
- **Bootstrap + jQuery UI + Select2** give a consistent UI foundation.

### Practices to improve

| Issue | Location / example | Recommendation |
|-------|--------------------|----------------|
| **Duplicated API base URL** | Hardcoded `https://www.cyrusbavarian.com/cynoteapi/index.php/` in many JS and PHP files. | Define a single constant (e.g. in a small `config.js` and/or PHP config) and reference it everywhere. |
| **Inline scripts** | Large `<script>` blocks in `login.php`, `create.php`, `home.php`. | Move to separate JS files (e.g. `login.js`, `create.js`); keeps markup cleaner and improves caching and testability. |
| **Mixed patterns** | Some flows use PHP proxy (`getNotes.php` → cynoteIF), others use direct JS → API. | Prefer one pattern for a given flow; for this app, direct JS → API is already dominant—consider removing or clearly documenting the PHP proxy path. |
| **Magic strings** | Endpoint paths and keys like `"result"`, `"comment"`, `"data"` repeated. | Introduce constants or a small API response helper so typos and renames are easier to manage. |
| **Dead / redundant code** | `baseIF::getBody()` uses GET with a `body` option (non-standard); `queryAPIblah` and commented blocks. | Use correct HTTP verb and options (e.g. POST when sending a body); remove or implement unused methods; clean comments. |
| **Config in repo** | `inc/config.php` and `create.php` contain DB credentials and reCAPTCHA site key. | Move secrets to environment variables or a non-committed config file; never commit production credentials. |

---

## 3. Critical Concerns (Security, Architecture, Bugs)

### Security

| Concern | Severity | Details | Recommendation |
|---------|----------|--------|----------------|
| **Password hashing (client)** | High | Login and create send **MD5(password)** to the API. MD5 is broken and client-side hashing is not a substitute for server-side hashing. | **Server only:** store and verify passwords with a proper algorithm (e.g. **bcrypt** or **Argon2**) on the cynote API. Send plain password over HTTPS; do not send MD5 from the client as the “password.” |
| **Credentials in repo** | High | `inc/config.php` defines DB host, user, password; reCAPTCHA site key in `create.php`. | Use environment variables (e.g. `getenv('DB_PASSWORD')`) or a local config that is gitignored; inject keys via build or server config. |
| **SQL injection** | High | `php/saveNote.php` builds SQL with string concatenation (`$COMMENT`, `$CAT`, `$RAWID`, `$username`, `$TYPE`). Manual escaping is insufficient. | Use **prepared statements** (parameterized queries) for all user input. Remove direct concatenation of input into SQL. |
| **XSS** | Medium | `home.php` echoes `$_GET['user']` unescaped: `echo $_GET['user'] . "NOTE";`. Note content is rendered as HTML. | Escape all dynamic output: `htmlspecialchars(..., ENT_QUOTES, 'UTF-8')` in PHP; in JS, avoid raw `.html()` with untrusted data or sanitize (e.g. DOMPurify) when rendering API content. |
| **JWT storage** | Medium | JWT in `localStorage` is readable by any script on the page; vulnerable to XSS. | Prefer **httpOnly, Secure, SameSite cookies** for the access token so JS cannot read it; use a small backend endpoint to attach the cookie to API requests if you need to call the API from the same origin. Alternatively, keep localStorage but harden XSS (CSP, escaping, minimal inline script). |
| **Cookie without check** | Low | `baseIF::getBody()` uses `$_COOKIE["jwt"]` without checking `isset()`; can cause undefined index or wrong behavior. | Check `isset($_COOKIE["jwt"])` and return a clear error or redirect to login before calling the API. |

### Architecture / consistency

| Concern | Details | Recommendation |
|---------|--------|----------------|
| **Dual auth model** | Main app uses JWT + cynote API; `saveNote.php` uses **session** + direct DB. So “notes” are saved in two different ways. | Prefer a single auth and data path: either all note operations go through the cynote API with JWT, or the PHP proxy is the only writer and uses the same auth as the rest of the app. If `saveNote.php` is legacy, deprecate it and use the API for create/update. |
| **Hardcoded external API** | Environment (dev/staging/prod) cannot be switched without editing many files. | Put API base URL in config (env or config file) and use it in both PHP and JS (e.g. via a generated `window.API_BASE` or a single PHP variable echoed into a script tag). |

### Bugs

| Bug | Location | Fix |
|-----|----------|-----|
| **Create-account redirect** | `create.php`: after successful create, code checks `if(result)` but `result` is never defined (should be `jsonthing["result"]`). | Use `if (jsonthing["result"])` so successful account creation redirects to `login.php`. |
| **Login Content-Type** | Login sends `Content-type: application/x-www-form-urlencoded` but body is `JSON.stringify(...)`. | Either send as `application/json` or encode body as `application/x-www-form-urlencoded`; ensure the API expects the same. |
| **Artificial delay** | Login and create use `await new Promise(r => setTimeout(r, 2000))` (2 s delay). | Remove or reduce to a short delay only if needed for UX (e.g. minimum loading state); avoid fixed long delays. |

---

## 4. Better Methods / Standards for User Flows

| Flow | Current | Better approach |
|------|--------|------------------|
| **Login** | Form `action="authenticate.php"` but submit is intercepted; JS posts to API; JWT stored in cookie + localStorage. | Use a single path: either (a) form POST to a server endpoint that calls the API and sets an httpOnly cookie, or (b) pure client-side: form `action="#"`, no server-side auth page; send JSON to API; document that tokens are in localStorage/cookie and secure the page (CSP, no sensitive data in URL). |
| **Session check** | Polling `user/status` on interval + on load; session expiry shows alert. | Keep polling or switch to a single check on load + on focus; on 401 or “Session Failed”, clear token and redirect to login (or show a “Session expired” modal with a login link). |
| **Create / Edit note** | Inline CKEditor and/or full edit page; save via POST to `note/save`. | Keep flow; add optimistic UI or at least disable save button and show “Saving…” until response; on failure, restore content and show error. |
| **Errors** | Mixed: `alert()`, `console.log`, sometimes no feedback. | Standardize: (1) global or per-page error handler for fetch failures; (2) display API `comment`/message in UI; (3) log to console in development only. |
| **Logout** | Clear localStorage and reload. | If using cookies, clear the auth cookie (e.g. via a small logout endpoint or by setting cookie expiry); then clear localStorage and redirect to login. |

---

## 5. Easiest Way to Modernize

Prioritizing **least disruption** and **quick wins**:

### Phase 1 — Quick wins (no framework change)

1. **Config and secrets**  
   - Add a single `config.php` (or `.env`) for API base URL and secrets; gitignore secrets.  
   - Generate a small `config.js` or inline `<script>window.API_BASE = "<?= htmlspecialchars(API_BASE) ?>";</script>` so all JS uses one base URL.

2. **Security fixes**  
   - Escape output: `htmlspecialchars($_GET['user'], ENT_QUOTES, 'UTF-8')` in `home.php`.  
   - Fix create-account bug: use `jsonthing["result"]`.  
   - In `baseIF::getBody()`, check `isset($_COOKIE["jwt"])` before using it.  
   - If `saveNote.php` is still used: switch to prepared statements and/or migrate that flow to the API.

3. **Auth and passwords**  
   - Plan with the cynote API owner to move to server-side bcrypt/Argon2 and stop sending MD5 from the client.  
   - Optionally move JWT into httpOnly cookie and add a tiny backend “proxy” that forwards requests with the cookie to the API.

4. **UX**  
   - Replace key `alert()` calls with a small toast or inline message component.  
   - Add a simple loading state (e.g. disabled button + “Loading…”) on login and create.

5. **Code hygiene**  
   - Extract inline scripts from `login.php` and `create.php` into `login.js` and `create.js`.  
   - Remove or document the PHP proxy (getNotes, getCategories, check) and prefer direct JS → API where possible.

### Phase 2 — Optional front-end modernization

- **Option A — Keep PHP templates, modernize JS**  
  - Introduce a minimal build (e.g. Vite or Webpack) and ES modules.  
  - Keep pages as PHP-rendered HTML; replace or wrap legacy scripts with small modules that use the shared API client and config.  
  - Add a simple error/loading component and use it across pages.

- **Option B — Introduce a small SPA layer**  
  - Add a React or Vue app for the “app” shell (e.g. everything after login: home, note list, edit).  
  - Keep login/create as simple PHP + JS pages that set the token and redirect into the SPA.  
  - SPA uses the same cynote API; no need to change the API for this step.

- **Option C — Full SPA**  
  - Rebuild the whole UI as a single-page app (React/Vue/Svelte) with client-side routing.  
  - PHP is then only for serving the static bundle and maybe a single “index” page.  
  - Best long-term for a rich, app-like UX; highest effort.

Recommendation: **complete Phase 1 first** (config, security, bug fixes, small UX improvements). Then, if you want a more maintainable and testable front end without a full rewrite, **Phase 2 Option A** is the easiest next step; Option B or C can follow if you need a more app-like experience.

---

## 6. Summary Table

| Category | Priority | Action |
|----------|----------|--------|
| **Security** | Critical | Stop MD5 password from client; use server-side bcrypt/Argon2. Move secrets to env; fix SQL injection in saveNote; escape output (XSS); optional: httpOnly cookie for JWT. |
| **Bugs** | High | Fix create-account redirect (`jsonthing["result"]`); fix login Content-Type vs body; guard `$_COOKIE["jwt"]` in baseIF. |
| **Config** | High | Single API base URL and secrets in config/env; no hardcoded credentials in repo. |
| **Architecture** | Medium | Unify auth/data path (API vs session+DB); document or remove PHP proxy. |
| **UX** | Medium | Loading states; replace alert() with inline/toast messages; basic form and error handling. |
| **Code quality** | Medium | Extract inline scripts; shared config/constants; remove dead code. |
| **Modernization** | Lower | Phase 1 first; then optional build step + ES modules or SPA for the main app. |

This should give you a clear, ordered list of improvements and a path to modernize without a full rewrite.
