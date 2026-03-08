# Cynote Website — Purpose, Architecture & User Functions

## Purpose

**Cynote** (CyrusBavarian.com) is a **personal note-taking and thought repository** web application. From the site’s own description:

> *"Bask in the freedom of your own thought repository. Create and share notes and make things a little easier."*

Users can:

- Create, edit, delete, and organize notes by category  
- Mark notes as public or private  
- Search and browse their (and optionally other users’) notes  
- Customize appearance (font, colors)  
- Create an account and log in via JWT (JSON Web Tokens)  
- Send feedback/contact messages  

The backend data and API live on an **external API** at `https://www.cyrusbavarian.com/cynoteapi/`. The code in `src/` is the **front-end website** that serves HTML/JS and, in a few places, uses PHP as a thin proxy to that API.

---

## Architecture (High Level)

| Layer | Technology | Role |
|-------|------------|------|
| **Pages** | PHP (e.g. `index.php`, `home.php`, `login.php`, `create.php`, `note.php`, `edit.php`) | Serve HTML and include JS/CSS. No heavy server logic; mostly entry points. |
| **Front-end logic** | JavaScript (jQuery, Select2, CKEditor, Masonry) | UI, forms, and **direct `fetch()` calls to the cynote API** with JWT from `localStorage`. |
| **API client (browser)** | `js/cynoteIF.js` | Class `cynoteIF` with `queryAPI(url, params, func)` and `postAPI(url, body, func)` — adds `Authorization: Bearer <jwt>` and calls the external API. |
| **Optional PHP proxy** | `php/baseIF.php`, `php/cynoteIF.php` | Used by a few PHP endpoints (`getNotes.php`, `getCategories.php`, `check.php`) to call the API **server-side** with JWT from `$_COOKIE['jwt']`. |
| **Backend** | **External** — `https://www.cyrusbavarian.com/cynoteapi/index.php/` | Real auth, user, and note logic (not in this repo). |

So:

- **Primary path:** Browser → JavaScript (`cynoteIF`) → **direct HTTP** to cynote API (JWT in header).  
- **Secondary path:** Browser → PHP page (e.g. `getNotes.php`) → `cynoteIF` → `baseIF::getBody()` (Guzzle + cookie JWT) → cynote API.

---

## User Functions

| Function | Where | How it hits the backend |
|----------|--------|---------------------------|
| **Log in** | `login.php` | JS `fetch` → `cynoteapi/index.php/auth/login` (POST, username + MD5 password). JWT stored in cookie + `localStorage`. |
| **Create account** | `create.php` | JS `fetch` → `cynoteapi/index.php/auth/create` (POST, reCAPTCHA, username/email/password). |
| **Session check** | `home.php` (on load + periodically) | `cynoteIF.queryAPI` → `cynoteapi/index.php/user/status` (GET, JWT). Shows/hides Login vs Logout. |
| **Logout** | Header “Logout” | Clears `localStorage` JWT and reloads. |
| **Load categories** | Home (new note dialog, search) | `cynoteIF.queryAPI` → `cynoteapi/index.php/note/categories`. |
| **Load notes by category** | Home (category chosen in search) | `cynoteIF.queryAPI` → `cynoteapi/index.php/note/notes?category=...`. |
| **Search** | Home (Select2 search) | Select2 AJAX → `cynoteapi/index.php/note/search` (JWT in headers). Can return categories or note previews. |
| **Create note** | Home “Create” → category select | `cynoteIF.queryAPI` → `cynoteapi/index.php/note/create` (GET with category). |
| **Open note** | Note card “open” or search result | Opens `note.php?id=<noteid>` or `edit.php?id=<noteid>`. |
| **View note** | `note.php` | `cynoteIF.queryAPI` → `cynoteapi/index.php/note/note?noteid=...` → render HTML. |
| **Edit note** | Home (inline CKEditor) or `edit.php` | Same API: load via `note/note`, save via `note/save` (POST body: noteid + note content). |
| **Save note** | Home or edit page | `cynoteIF.postAPI` → `cynoteapi/index.php/note/save` (JSON body). |
| **Delete note** | Home (delete button + confirm) | `cynoteIF.postAPI` → `cynoteapi/index.php/note/delete`. |
| **Toggle public/private** | Home (secure icon on note) | `cynoteIF.postAPI` → `cynoteapi/index.php/note/toggleSecure`. |
| **User list (search other users)** | Home → user menu | `cynoteIF.queryAPI` → `cynoteapi/index.php/user/list`. Then open `?user=<username>`. |
| **Preferences** | Home → menu (font, color, bg) | Load: `user/getPrefs`. Save: `user/setPrefs` (POST). |
| **Recent / Help** | Home “Recent” / “About” | `cynoteIF.queryAPI` → `cynoteapi/index.php/note/custom?mode=recent|help`. |
| **Feedback / Contact** | Home “Feedback” dialog | `cynoteIF.postAPI` → `cynoteapi/index.php/note/contactMe` (POST body). |

---

## Connection Diagram: Front-End ↔ Backend API

The diagram below shows how **user input** on the front-end (pages and JS) connects to the **backend API** (cynoteapi). Two paths are shown: (1) **direct** from browser to API, and (2) **via PHP proxy** when a PHP script is the one calling the API.

```mermaid
flowchart TB
    subgraph FrontEnd["Front-End (src/)"]
        direction TB
        User["User (browser)"]
        Pages["PHP Pages\n(index.php, home.php,\nlogin.php, create.php,\nnote.php, edit.php)"]
        JS["JavaScript\n(home.js, edit.js, note.js)"]
        CynoteIF_JS["cynoteIF.js\n(queryAPI / postAPI)"]
        Pages --> JS
        User --> Pages
        User --> JS
        JS --> CynoteIF_JS
    end

    subgraph PHPProxy["Optional PHP proxy (src/php/)"]
        getNotes["getNotes.php"]
        getCategories["getCategories.php"]
        check["check.php"]
        CynoteIF_PHP["cynoteIF.php\n(cmd: get, getCategories, …)"]
        BaseIF["baseIF.php\n(Guzzle + JWT from cookie)"]
        getNotes --> CynoteIF_PHP
        getCategories --> CynoteIF_PHP
        check --> CynoteIF_PHP
        CynoteIF_PHP --> BaseIF
    end

    subgraph Backend["Backend API (external)"]
        API["cynoteapi\nhttps://www.cyrusbavarian.com/cynoteapi/index.php/"]
        Auth["auth/login, auth/create"]
        UserAPI["user/status, user/list,\nuser/getPrefs, user/setPrefs"]
        NoteAPI["note/categories, note/notes,\nnote/note, note/create,\nnote/save, note/delete,\nnote/search, note/custom,\nnote/contactMe, note/toggleSecure"]
        API --> Auth
        API --> UserAPI
        API --> NoteAPI
    end

    JWT_Store["JWT in cookie +\nlocalStorage"]

    %% Primary path: Browser JS → API (direct)
    CynoteIF_JS -->|"GET/POST + Authorization: Bearer JWT"| API
    CynoteIF_JS --> JWT_Store

    %% Login/Create: form submit → JS fetch → API (no PHP proxy)
    User -->|"Login / Create account"| JS
    JS -->|"fetch auth/login or auth/create"| API
    API -->|"access + refresh tokens"| JWT_Store

    %% Secondary path: PHP proxy (used by getNotes, getCategories, check)
    Pages -.->|"e.g. include / form post"| getNotes
    BaseIF -->|"GET + Cookie: jwt"| API
```

### Data flow summary

1. **Login / Create account**  
   User submits form → JS prevents default → `fetch(cynoteapi/.../auth/login` or `auth/create`) → API returns JWT → stored in cookie and `localStorage`.

2. **All other authenticated actions (from the UI)**  
   User interacts with home/edit/note pages → JS (e.g. `cynoteIF.queryAPI` / `postAPI`) → `fetch(cynoteapi/.../user/...` or `note/...`) with `Authorization: Bearer <jwt>` from `localStorage` → API responds with JSON → JS updates UI.

3. **Server-side proxy path (optional)**  
   A PHP page (e.g. that includes or posts to `getNotes.php`, `getCategories.php`, or `check.php`) uses `cynoteIF` → `baseIF::getBody()` which uses Guzzle to call the same cynote API URL with JWT from `$_COOKIE['jwt']`, then returns the API response. Most of the app uses the direct JS → API path instead.

---

## File Roles (excluding `src/apps/` and `src/vendor/`)

| Path | Role |
|------|------|
| `index.php` | Redirects to `home.php`. |
| `home.php` | Main app: note grid, search, create, edit, delete, preferences, contact. |
| `login.php` | Login form; JS posts to cynote API auth/login. |
| `create.php` | Account creation form; JS posts to cynote API auth/create. |
| `note.php` | View single note by `?id=`. |
| `edit.php` | Edit single note by `?id=` (CKEditor). |
| `check.php` | Server-side session check via cynoteIF → API user/status. |
| `fxn.php` | Dev/debug (headers, user status). |
| `privacy.php`, `tos.php` | Static policy pages. |
| `inc/config.php` | DB/config constants (used by legacy PHP; main app uses API). |
| `inc/bootstrap.php` | Requires config + `php/baseIF.php`. |
| `php/baseIF.php` | Base class: Guzzle GET to cynote API with JWT from cookie. |
| `php/cynoteIF.php` | Extends baseIF; `cmd()` builds API URLs and calls getBody/queryAPI. |
| `php/getNotes.php`, `php/getCategories.php` | Thin proxies: call cynoteIF with user/getNotes or cat/get, output JSON. |
| `js/cynoteIF.js` | Browser API client: queryAPI (GET), postAPI (POST), JWT from localStorage. |
| `js/home.js` | Home UI: session, categories, notes, create, save, delete, secure, prefs, contact. |
| `js/edit.js` | Edit page: load note, CKEditor, save via note/save. |
| `js/note.js` | Note view: load note by id and render. |

This should give you a clear picture of the site’s purpose, architecture, user functions, and how the front-end connects to the backend API.
