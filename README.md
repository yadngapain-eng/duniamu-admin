# Duniamu Admin Panel + AI Writer

Admin Control Panel untuk website **Duniamu** (https://duniamu.my.id).

## Fitur
- 📊 Dashboard statistik
- 💰 Approve/Reject withdraw
- 📚 CRUD novel (tambah/edit/hapus)
- 👥 Manajemen user (+koin / ban)
- 🤖 AI Writer — generate & simpan novel/bab otomatis

## Cara Pakai
1. Login dulu di https://duniamu.my.id
2. Buka `index.html` (host ke GitHub Pages / Cloudflare Pages)
3. Token & username otomatis terbaca dari localStorage

## Backend Endpoint yang Dibutuhkan
| Method | Endpoint | Fungsi |
|---|---|---|
| GET | `/api/admin/stats` | Statistik dashboard |
| GET | `/api/admin/withdraws` | List withdraw |
| POST | `/api/admin/withdraw/:id/approve` | Setujui |
| POST | `/api/admin/withdraw/:id/reject` | Tolak |
| GET | `/api/admin/novels` | List novel |
| POST | `/api/admin/novel` | Buat novel |
| PUT | `/api/admin/novel/:id` | Edit novel |
| DELETE | `/api/admin/novel/:id` | Hapus novel |
| GET | `/api/admin/users` | List user |
| POST | `/api/admin/user/:id/coins` | Tambah koin |
| POST | `/api/admin/user/:id/ban` | Ban user |
| POST | `/api/admin/ai` | AI writer (mode: novel/chapter/delete) |

## AI Endpoint Body
```json
{ "mode": "novel|chapter|delete", "prompt": "ide cerita", "novel_id": 123 }
```

## Deploy
Push ke GitHub -> aktifkan GitHub Pages dari branch `main` folder `/` -> buka URL.