# LMS Mobile App

An offline-first learning app built with **Flutter** for students with unstable internet.

The goal was not to add many features. It was to make the basics dependable: **open your courses, continue learning, and keep your progress.**

## The problem and the solution

| What students face | How the app helps |
|---|---|
| Internet drops while studying | Course data is saved on the phone |
| Progress gets lost | Progress is saved locally first, then sent to the server |
| Video starts from the beginning | Playback resumes from the saved position |
| Unsure whether work was saved | Profile shows the number of pending updates |
| Logging out loses unsynced work | A warning appears before logout |

## Features

- **Home:** enrolled courses with completion percentage
- **Courses:** course catalog, course details, lesson list and free enrollment
- **Player:** video playback, resume, save position and mark complete
- **Offline progress:** queued on the device and synced later
- **Profile:** user details, pending sync count, "Sync now" and safe logout

## What works offline

| Action | Offline |
|---|---|
| View previously saved courses and lessons | Yes |
| Save progress (queued for sync) | Yes |
| Play video | No, internet required |
| Enroll in a course | No, internet required |

## Tech stack

Flutter, MVVM with repository pattern, Provider, SQLite (`sqflite`), REST API, `video_player`.

```text
View → ViewModel → Repository → SQLite / REST API
```

```text
lib/
├── core/        # database, network
├── data/        # models, repositories
├── viewmodel/   # screen state and logic
├── view/        # screens
├── widgets/     # reusable UI
├── res/         # colors, URLs
└── routes/      # named routes
```

## How sync works

1. Progress is saved in SQLite.
2. If online, it is sent with `PUT /lessons/{id}/progress`.
3. If offline or the request fails, it is added to a queue with a UUID v4 `mutationId`.
4. The queue is sent with `POST /sync/push`.
5. `GET /sync/pull` brings server progress back, for example after logging in again.

## Run the project

```bash
git clone <YOUR_GITHUB_REPO_URL>
cd lms_app
flutter pub get
flutter run
```

**Test account:** `student@lms.test` / `password123`

API documentation: https://jobs-task-api.bornocode.com/docs

## Problems solved during development

| Problem | Fix |
|---|---|
| `no such table` crash on devices with an older database | Tables are now checked on create, open and upgrade |
| Sync rejected with `422` | Mutation IDs changed to UUID v4; invalid old rows are removed |
| Progress showed 0 after logging in again | Progress is restored using `/sync/pull` |

## Known limitations and next steps

- **Automatic token refresh** is not implemented yet. When the access token expires, the student has to log in again.
- **Offline video download** is not supported.
- **Background sync** is not implemented. Sync can be run from the Profile screen.
- **Automated tests** need to be expanded, especially for sync.

## Links

- APK: https://drive.google.com/drive/folders/1LWXJuDElZI0UfzY_XvnX8Z1bN61YPno-
- Approach document: https://drive.google.com/drive/folders/1Z7NqE5sfNWbnctgpBczTPafnDO4gaQSw
