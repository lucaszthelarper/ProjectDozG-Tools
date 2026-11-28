<div align="center">

![PDozG Logo](readme-res/logo/logo.jpg)

# ProjectDozG

**A lightweight, feature-rich custom One UI ROM builder.**

[![Official Website](https://img.shields.io/badge/Official%20Website-ProjectDozG-1f6feb?style=for-the-badge)](https://dai-doz.github.io/ProjectDozG-Official-site)
[![Telegram Group](https://img.shields.io/badge/Telegram-Join%20Group-2AABEE?style=for-the-badge&logo=telegram)](https://t.me/ProjectDozGOfficialGroup)
[![License: GPL v3](https://img.shields.io/badge/License-GPL%20v3-2ea44f?style=for-the-badge)](LICENSE)

</div>

---

## 📌 Overview

ProjectDozG is a work-in-progress custom One UI platform that started on the **One UI 7 Vanilla** platform and has since evolved into a stable daily-driver ROM. The first release shipped on **April 14** with an **One UI 8 / S23FE** base, and development continues toward a faster, cleaner and more capable experience.

Thanks to everyone who has used the project and contributed. 💙

| Detail | Value |
| :--- | :--- |
| **Base** | Universal UI 6.1 - 9 / Base: Universal |
| **First release** | April 14 |
| **Focus** | Performance · Stability · Privacy · Clean UX |
| **Status** | Active development |

---

## 📱 Supported Devices

| Device | Model | Fingerprint |
| :--- | :--- | :--- |
| Samsung Galaxy A22 | SM-A225F | Sidemount-FP |
| Samsung Galaxy Note 20 Ultra 4G | SM-N985F | FOD |
| Samsung Galaxy A12s | SM-A127F | Sidemount-FP |
| Samsung Galaxy A06 4G | SM-A065F | Sidemount-FP |

> **Device configs are stored in [`platform/<MODEL>/`](platform/).** Each build verifies `config`, `floating_feature.xml` and `Stock/` locally — no device configs are downloaded from an external repository.

---

## ✨ Key Features

| Category | Highlights |
| :--- | :--- |
| ⚡ **Performance** | System optimization · Heavy debloat (removed unnecessary apps & services, including Samsung DeX and Bixby) · Smoother UI · Optimized background processes · Better battery efficiency |
| 🧩 **Functionality** | Screenshot anywhere (global) · Built-in screen recorder · More floating features · Full edge features · Stock device configs · Extra brightness · Object, shadow and reflection remover · Multi-user support · Camera privacy toggle |
| 🔗 **Integration** | [BluetoothLibraryPatcher](https://github.com/3arthur6/BluetoothLibraryPatcher) |

---

## 🔐 Security & Privacy

- Secure Folder support
- Essential security components retained
- Stable and safe daily-driver experience

---

## 🎯 Project Goal

To deliver a lightweight yet fully featured Samsung One UI ROM that balances:

1. **Performance**
2. **Stability**
3. **Essential features**
4. **A clean user experience**

---

## 🚀 How to Use

### 1. Fork the repository

Give the repo a ⭐ star, then fork it to your GitHub account.

### 2. Run the workflow

1. Open your forked repository.
2. Go to the **Actions** tab.
3. Select **ProjectDozG Tools**.
4. Click **Run workflow**.

### 3. Or run it locally

```bash
bash run.sh <STOCK_DEVICE> <TARGET_DEVICE> <USE_UI_8_TETHERING_APEX> <OUTPUT_FILESYSTEM>
```

---

### 4. Notes

- Please use 5.10 for Android 17 + [ OneUI 9 + ] and 4.19 for android 14 - 16.2 [ OneUI 6 - OneUI 8.5 ] , in fact you can use 5.10 for OneUI 6 - 8.5

- Use latest Kernel file , and 5.10 flash via odin , 4.19 flash via custom recovery

- Known limit ,that flashable zip - super.img build only available for SM-A127 also this tools only support exynos so any base device with mediatek your device won't boot up !

- If OneUI 8.5 build not booting please use this [custom vendor](https://github.com/Dai-doz/android_vendor_a12snsxx/releases/download/A127FXXSDDXJ5/vendor.img) 

- Switch to 4.19 ? remember flash this stock [DTBO](https://t.me/folkvalleyfiles/17)

<details>
<summary><b>🙏 Credits & Acknowledgements</b></summary>

<br>

| # | Project | Author | Used for |
| :--- | :--- | :--- | :--- |
| 01 | [Samsung Firmware Downloader](https://github.com/topjohnwu/samloader-rs) | topjohnwu | Downloading Samsung firmware |
| 02 | [Multi Disabler](https://github.com/ianmacd/multidisabler-samsung) | ianmacd | Disabling Samsung security and data encryption |
| 03 | [Bluetooth Library Patcher](https://github.com/3arthur6/BluetoothLibraryPatcher) · [alternative](https://github.com/duhansysl/Bluetooth-Library-Patcher) | 3arthur6, duhansysl | Patching Samsung Bluetooth libraries |
| 04 | [UN1CA Project](https://github.com/salvogiangri/UN1CA) | salvogiangri | Knox Guard patch, SSRM patch and SELinux patch references |
| 05 | [App optimization stuck fix](https://github.com/ExtremeXT) | ExtremeXT | Fixing app optimization stalls |
| 06 | [ChatGPT](https://chat.openai.com) | — | Bash commands and functions for the project |
| 07 | [GoFile Uploader](https://github.com/Sushrut1101/GoFile-Upload) | Sushrut1101 | GoFile uploads |
| 08 | [OMC Decoder](https://github.com/fei-ke/OmcTextDecoder) | fei-ke | OMC decoding |
| 09 | [apktool](https://github.com/ibotpeaches/apktool) | iBotPeaches | Resource / smali patching |

</details>

<details>
<summary><b>📄 Licensing</b></summary>

<br>

This project is licensed under the **GNU GPL v3** — see the [LICENSE](LICENSE) file for details.

| Component | License |
| :--- | :--- |
| [android-tools](https://github.com/nmeum/android-tools) | Apache License 2.0 |
| [apktool](https://github.com/iBotPeaches/Apktool) | Apache License 2.0 |
| [erofs-utils](https://github.com/sekaiacg/erofs-utils) | GPL-2.0 / Apache-2.0 |
| [platform_build](https://android.googlesource.com/platform/build) | Apache License 2.0 |
| [e2fsprogs](https://github.com/tytso/e2fsprogs) | GPL-2.0 / LGPL-2.1 |
| [5.10 Kernel Repository](https://github.com/rsuntk/android_kernel_samsung_a12s-5.10) | Linux Kernel license |
| [4.19 Kernel Repository](https://github.com/ProjectDozG/android_kernel_samsung_a12s) | Linux Kernel license  |
| [5.10 vendor Repository](https://github.com/rsuntk/a12s-510_vendor) | No license |
| [4.19 vendor Repository](https://github.com/Dai-doz/android_vendor_a12snsxx) | No license  |

</details>

---

<div align="center">

Made with 💙 by the ProjectDozG team.

</div>
