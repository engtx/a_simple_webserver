# Prompt: Apply These Changes to the cynoteAPI Backend

Use this prompt in the **cynoteAPI** repository (or with the team that maintains `https://www.cyrusbavarian.com/cynoteapi/`) to implement the backend changes that pair with the cynote website updates.

---

## Context

The cynote **website** (this repo) has been updated for security, config, and UX. Several improvements require matching changes in the **cynoteAPI** backend. The API is assumed to be at `https://www.cyrusbavarian.com/cynoteapi/index.php/` with endpoints such as `auth/login`, `auth/create`, `user/status`, `note/save`, etc.

---

## 1. Password Handling (Critical)

**Current (insecure):** The website sends `MD5(password)` in the request body to `auth/login` and `auth/create`. MD5 is cryptographically broken, and hashing on the client does not replace proper server-side password storage.

**Required changes in cynoteAPI:**

- **Stop accepting or relying on client-side MD5.** Accept the password in **plain text** over **HTTPS** in the request body (e.g. a `password` field).
- **Store and verify passwords only on the server** using a proper algorithm:
  - **Preferred:** **bcrypt** (e.g. `password_hash()` / `password_verify()` in PHP) or **Argon2** (e.g. `PASSWORD_ARGON2ID`).
  - Do not store MD5 or plain-text passwords.
- **Migration:** For existing users whose passwords are stored as MD5:
  - Option A: On next successful login (verify current MD5), re-hash the submitted plain password with bcrypt/Argon2 and update the database; then stop accepting MD5 for that user.
  - Option B: Force a one-time password reset and store new passwords only with bcrypt/Argon2.

**Request format change:** The website will be updated (or can be updated) to send `password` as plain text in the JSON body to `auth/login` and `auth/create` once the API accepts it. Until then, the API can support both: accept either a `password` (plain) or a legacy `password` (MD5) and verify accordingly during migration.

---

## 2. Accept JSON for Auth Endpoints

**Current:** The website was sending `Content-Type: application/x-www-form-urlencoded` with a JSON body, which is inconsistent.

**Required:** Ensure `auth/login` and `auth/create` accept **`Content-Type: application/json`** and parse the **JSON body** for:

- `auth/login`: e.g. `username`, `password`, `remember`.
- `auth/create`: e.g. `username`, `email`, `password`.

The cynote website now sends JSON with `Content-Type: application/json` for these endpoints.

---

## 3. SQL and Input Handling (Critical)

**Required:** Any endpoint that executes SQL must use **prepared statements (parameterized queries)** for all user-controlled input. Do not build SQL by concatenating request parameters or body fields.

- Use placeholders and bind parameters for: note content, category, note id, user id, search terms, etc.
- Apply this to all note, user, and search-related endpoints.

---

## 4. (Optional) JWT in httpOnly Cookie

**Current:** The website stores the JWT in `localStorage` and in a cookie. Tokens in `localStorage` are readable by any script on the page (XSS risk).

**Optional improvement:** Support issuing the access token in an **httpOnly, Secure, SameSite cookie** so that JavaScript cannot read it. This would require:

- API: Set the JWT in a cookie in the login response (and optionally refresh token in another httpOnly cookie or secure mechanism).
- Website: Either call the API from same origin so the cookie is sent automatically, or use a small same-origin proxy that forwards requests and attaches the cookie.

If you implement this, the website can be updated to stop storing the access token in `localStorage` and rely on the cookie for authenticated requests.

---

## 5. Consistent JSON Response Shape

**Recommended:** Ensure all API responses use a consistent JSON shape so the website can handle errors reliably, for example:

- Success: `{ "result": true, "data": { ... }, "comment": "optional message" }`
- Error: `{ "result": false, "comment": "Human-readable error message" }`

For session expiry, the website checks `response.keyword === "Session Failed"`. Keep that behavior or document the new way to signal session expiry (e.g. a specific `keyword` or HTTP 401 with a JSON body).

---

## Summary Checklist for cynoteAPI

- [ ] **Passwords:** Accept plain `password` over HTTPS; store and verify with bcrypt or Argon2; plan migration off MD5.
- [ ] **Auth requests:** Accept `Content-Type: application/json` and JSON body for `auth/login` and `auth/create`.
- [ ] **SQL:** Use prepared statements for all user input; no string concatenation into SQL.
- [ ] **(Optional)** Support httpOnly cookie for JWT and document how the website should call the API.
- [ ] **(Optional)** Standardize JSON response shape and session-expiry signaling.

After the API supports plain `password` and JSON auth bodies, the cynote website can be updated to stop sending MD5 and to send plain passwords over HTTPS to complete the security improvement.
