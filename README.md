# Planet

Native iOS journal for houseplants. Photograph a plant, Gemini names it and writes a care sheet, and the app reminds you when to water. Journals live in your Supabase account.

## Setup

1. Install [XcodeGen](https://github.com/yonaskolb/XcodeGen) if you need to regenerate the project: `brew install xcodegen`
2. Get an API key from [Google AI Studio](https://aistudio.google.com/apikey)
3. Copy `Config/Secrets.xcconfig.example` to `Config/Secrets.xcconfig` and set:

```
GEMINI_API_KEY = your_key_here
GEMINI_MODEL = gemini-3.6-flash
SUPABASE_URL = https:/$()/YOUR_PROJECT_REF.supabase.co
SUPABASE_ANON_KEY = your_anon_public_key
```

The URL and anon key are under **Supabase → Project Settings → API**. Only the anon key belongs in the iOS app. Do not put the `service_role` key on the device.

Xcode `.xcconfig` files treat `//` as a comment, so write the URL as `https:/$()/abcd.supabase.co` (the empty `$()` keeps the slashes).

4. Copy `.env.example` to `.env` and set the **database** secret used only by the CLI (gitignored):

```
SUPABASE_DB_URL=postgresql://postgres:YOUR_DB_PASSWORD@db.YOUR_PROJECT_REF.supabase.co:5432/postgres
```

That URI is under **Project Settings → Database → Connection string**. Percent-encode special characters in the password.

5. Apply the SQL in `supabase/migrations/` (this creates tables, RLS, and the photo bucket):

```
./scripts/apply-migrations.sh
```

6. In **Authentication → Providers**, keep **Email** enabled. For local testing you can turn off **Confirm email**.

7. Generate (or regenerate) the Xcode project:

```
xcodegen generate
```

8. Open `Planet.xcodeproj` and run on an iPhone simulator or device.

The photo library flow works in Simulator. The camera requires a physical iPhone.

Identification calls the Gemini Developer API over HTTPS. The key lives in `Secrets.xcconfig` and is copied into the app Info.plist at build time. Do not ship a production build with a key in the client; Firebase AI Logic is the longer-term path.

## How tables are created

Tables are **not** created from the iOS app or the anon key. They come from versioned SQL files in `supabase/migrations/`. The apply script reads `SUPABASE_DB_URL` (or project ref + database password) from `.env` and runs `supabase db push`. That is how the remote Postgres schema stays in sync with the repo.

## What it does

- **Login** — email and password via Supabase Auth
- **My Plants** — photo grid of your journal
- **Add** — camera or library → Gemini identification → confirm nickname → save
- **Detail** — care sheet (light, water, humidity, fertilizer, pets, tips) and **I watered**
- **Today** — due and overdue plants, one-tap water
- Local notifications at 9:00 on the next watering day
- Plants, photos, language, and “has a house cat” sync to your Supabase account
