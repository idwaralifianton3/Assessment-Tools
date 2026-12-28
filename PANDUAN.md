# IAT Web: Cara Pasang

## A. Siapkan folder
1. Ekstrak zip.
2. Salin `icon.png` Anda ke folder `assets` (sejajar folder `fonts`). Nama harus persis `icon.png`, PNG asli, persegi (ideal 512x512 atau lebih).
3. Jika `lib` di laptop lebih baru, pakai `lib` dari laptop.

## B. Buat repo
1. github.com > **New repository** > nama `iat` > **Public** > Create.
2. **Settings > Pages > Source: GitHub Actions**.

## C. Unggah
1. Klik **uploading an existing file**.
2. Seret SEMUA isi folder (bukan foldernya) > **Commit changes**.
3. Pastikan `.github/workflows/web.yml` ikut terunggah. Jika tidak: **Add file > Create new file**, ketik nama `.github/workflows/web.yml`, tempel isinya, Commit.

Jangan unggah backup JSON atau Excel siswa.

## D. Tunggu build
1. Tab **Actions** > "Terbitkan Web" (beberapa menit).
2. Centang hijau: buka `https://USERNAME.github.io/iat/`.
3. Silang merah: buka langkah yang gagal, kirim tulisan galatnya.

## E. Pasang di HP (ikon di layar utama)
- Android (Chrome): menu titik tiga > **Tambahkan ke layar utama** / **Instal aplikasi**.
- iPhone (Safari): tombol Bagikan > **Tambah ke Layar Utama**.

## F. Pindahkan data
APK: Kelola > **Backup**. Web: Kelola > **Pulihkan dari file backup**.
Lakukan Pulihkan dari ikon layar utama (di iPhone datanya bisa terpisah dari Safari).

## Update
Unggah berkas yang berubah ke repo; web terbit ulang otomatis.
Jika tampilan masih versi lama, muat ulang halaman.
