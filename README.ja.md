# DroidVM GPU · Windows 11 ARM64

[English](README.md#english) · **日本語** · [Русский](README.md#русский)

**DroidVM 上の Windows 11 ARM64** 向け、非公式の VirtIO-GPU ドライバーです。ドライバー本体の作者は **anonymix007 と DroidVM チーム**です。

このリポジトリ（[realryo1/droidvm-win11-gpu-driver](https://github.com/realryo1/droidvm-win11-gpu-driver)）は [Gl1ch5/droidvm-win11-gpu-driver](https://github.com/Gl1ch5/droidvm-win11-gpu-driver) のフォークです。上流の `main` に追従し、その上に[フォーク独自の変更](#フォーク独自の変更)を載せています。

> **非公式ビルドです。** 販売は禁止で、一切の保証はありません。インストーラーには「Qualcomm Adreno 750 GPU Driver」「Qualcomm Incorporated」と表示されますが、**Qualcomm の公式リリースではありません**。インストール前に VM のディスクを複製してください。セットアップはテスト証明書を信頼済みにし、TESTSIGNING を有効にします。ビルド・パッケージ・パッチが原因の不具合を、ドライバー作者に報告しないでください。

## 上流の状況（2026-12-17 時点）

上流の[ビルド 104](https://github.com/Gl1ch5/droidvm-win11-gpu-driver/releases/tag/build-104)（`20.15.1.104`）は KhanhNguyen9872 氏のコミュニティビルドを再ビルドせずに転載したものです。[テスト履歴](docs/STATUS.md)（ロシア語）

- **Adreno 829：デスクトップの GPU アクセラレーションは滑らかに動き、テストした端末では表示崩れもありません。** タスクマネージャーに GPU の負荷とメモリ使用量が出ます。FurMark は Mesa OpenGL 4.6 で約 7 FPS（短時間のテスト）。
- **以前の実機テスト：** 1920×1080 でデスクトップのアクセラレーション、Direct3D 10/11、ブラウザーの描画、タッチが動作。D3D12 のデバイス作成は再テストが必要です。
- **ビルド 104** には、表示変更時の WDDM 2.4 `0x3B` クラッシュの修正と、回転後のカーソル位置・形の修正が入っています。ネイティブの Freedreno OpenGL、Turnip Vulkan、clvk OpenCL を同梱しています。

## 貢献者

- [Nguyễn Văn Khánh (@KhanhNguyen9872)](https://github.com/KhanhNguyen9872) — ビルド 104、OpenGL / OpenCL、WDDM クラッシュ修正、カーソル回転など。
- [@realryo1](https://github.com/realryo1) — Vulkan ICD パス修正、画面回転・スキャンアウト数制限、VP9 修正・デコード待ちの遅延（上流 `c7e80e9` で取り込み）、WSL での KMD ローカルビルド（上流 `f0a35f1` の元）。

## フォーク独自の変更

上流 `main` に対して、次を追加しています。各変更の詳細はコミットメッセージにあります。

- **タスクマネージャーの Video Decode / Video Encode グラフ**：KMD パッチ `0018` と D3D11 パッチ `0012`・`0013`。デコード／エンコードが終わるたびに、ホストと通信しない軽量なパケットを該当エンジンに投げて、処理時間を表示させます。`VIRTIO_WDDM_VDEC_METER=0`・`VIRTIO_WDDM_VENC_METER=0` で無効にできます。
- **ハードウェアエンコーダー MFT（H.264 / HEVC）を x64 アプリでも使用可能に**：INF が登録する `mft_*_encoder_arm64.dll` を ARM64X の pure forwarder にし、ARM64 プロセスは `_native.dll`、x64 エミュレーションのプロセス（OBS Studio など）は `_arm64ec.dll` を読み込みます。
- **エンコーダー MFT の修正**：D3D11 パッチ `0014`（FFmpeg `mfenc` が長さ 0 以下のサンプルを渡したときにフレームレートから補う）、`0015`（OBS で数フレームごとに止まる問題への対策。出力キューとホスト処理中の数を分離）。
- **present 待ちイベントの修正**：D3D11 パッチ `0016`。上流 `0008` のイベント使い回しで、待ちが時間切れになったイベントは使い回さずに閉じます（フェンスが後でそのイベントを立て、次のフレームの待ちが素通りするのを防ぐ）。
- **PERF60**：D3D11 パッチ `0011`。動画デコードの処理時間を 60 フレームごとにログへ 1 行出します（UMD のログが有効なときだけ）。
- **ローカルビルドの拡張**：`scripts/local-build.ps1 -Target kmd|d3d11|arm64|arm64ec|all` と、署名済み zip を作る `scripts/pack-local.ps1`（[docs/WSL.md](docs/WSL.md)）。
- **udmabuf モジュールのビルド**（`.github/workflows/udmabuf.yml`、手動実行）：ホスト（android16-6.12）用に Droid-VM/gunyah_host_mod の `udmabuf`（`msm_prime` 対応）をビルドします。VPU の Qualcomm msm_vidc（直接方式）バックエンドで必要です。

フォークの CI（`main` への push）はプレリリース `build-N`（ドライバーバージョン `20.15.1.N`）を作ります。ローカルビルドは `20.15.100.N` です。

## DroidVM の必要な設定

- Graphics：Renderer **VirGL**、Graphics API **Native Context**、Host driver **DRM to KGSL**、Virtio-GPU → **Enable display device** をオン、解像度 **1920x1080**。
- Protected VM：**Pseudo Unprotected**。VM のメモリは **5 GB 以上**を推奨（Windows には 3 GB では足りません）。GPU プールは VM メモリの末尾に置かれるので、メモリや「Command buffer pool size」を変えるときは、先にアプリ（「System」→「Apply」）で同じ値を設定してください。設定しないと画面が真っ黒になります。
- 非常時：Enable display device をオフにすると、ドライバーなしで Windows が起動します。

## DroidVM GPU アプリ

`DroidVM-GPU.exe`（リリース `app-latest`）：ドライバーと GPU の状態、負荷、ログのアップロード、Turnip の修正の切り替え、新しいドライバービルドのインストール。自分自身を更新し（1 分ごとに確認）、新しいドライバービルドを通知します。ドライバーはボタンを押したときだけインストールされます。

## ダウンロード

[Releases](../../releases) を参照してください。

| ファイル | 内容 |
|---|---|
| `DroidVM-GPU-Setup.exe` | インストーラー：テスト証明書とドライバーを入れ、再起動を促します |
| `DroidVM-GPU-Uninstall.exe` | 元に戻す：ドライバーと証明書を削除し、（インストーラーが有効にした場合は）TESTSIGNING をオフにします |
| `DroidVM-GPU-driver.zip` | 同じパッケージ。`pnputil` や `install.ps1` で手動インストールする用 |
| `DroidVM-GPU-Logs.cmd` | 任意。ログをアップロードし、クラッシュダンプを grzxk.ru に送ることがあります |
| `SHA256SUMS.txt` | チェックサム |

## インストール

1. **VM のディスクを複製（コピー）します。** カーネルドライバーは実験的なものです。Windows が起動しなくなったときは、複製を戻すのが一番簡単です。
2. DroidVM で、Windows を起動する前に Hugepage の予約（約 3 GB）を有効にします。
3. Windows の中で `DroidVM-GPU-Setup.exe` を管理者として実行します。次のことを行います。
   - 復元ポイントの作成（システムの保護が有効な場合）
   - 証明書 `DroidVM GPU Test (unofficial build)` を（ローカルコンピューターの）「信頼されたルート証明機関」と「信頼された発行元」に追加
   - テスト署名の有効化 `bcdedit /set testsigning on`（テスト署名のカーネルドライバーはこれがないと読み込まれません。セキュアブートがオンだと不可）
   - `pnputil /add-driver ... /install` でドライバーをインストール
   - 再起動を促す
4. 再起動後、デバイスマネージャーでドライバーのバージョンを確認します。
5. DroidVM のグラフィックモードは **Native Context** にしてください（上記の設定）。**Vulkan**（Venus）モードには対応していません。

ログ：`C:\ProgramData\DroidVM-GPU\install.log`、`uninstall.log`

## 元に戻す

次のいずれかを行ってから再起動します。

- 「設定 → アプリ → インストールされているアプリ → Qualcomm Adreno 750 GPU Driver → アンインストール」
- `DroidVM-GPU-Uninstall.exe`
- 手動（管理者の PowerShell）：
  ```powershell
  pnputil /enum-drivers   # virtio_wddm_rs.inf の oemNN.inf を探す
  pnputil /delete-driver oemNN.inf /uninstall /force
  bcdedit /set testsigning off
  ```
- Windows が起動しない場合は、VM ディスクの複製を戻します（またはセーフモードでドライバーを削除）。

削除後、Windows は「Microsoft Basic Display Adapter」に戻ります。

## 中身

| パッケージのファイル | ソース |
|---|---|
| `virtio_wddm_rs.sys` — WDDM カーネルドライバー（Rust） | [Droid-VM/virtio-drivers-windows-rs](https://github.com/Droid-VM/virtio-drivers-windows-rs/tree/wip/winvpu) |
| `virtio_media.sys` — VirtIO-Media（VPU）ドライバー、`mft_*_encoder_*.dll` — エンコーダー MFT | 同上、[Droid-VM/virtio-d3d11](https://github.com/Droid-VM/virtio-d3d11/tree/wip/winvpu) |
| `dx11um_virtio.dll` — DirectX 10/11（DXVK を内蔵） | [Droid-VM/virtio-d3d11](https://github.com/Droid-VM/virtio-d3d11/tree/wip/winvpu)、[Droid-VM/dxvk](https://github.com/Droid-VM/dxvk) |
| `dx12um_virtio.dll` — DirectX 12 | [Droid-VM/virtio-d3d12](https://github.com/Droid-VM/virtio-d3d12/tree/wingpu) + [Droid-VM/vkd3d-proton](https://github.com/Droid-VM/vkd3d-proton/tree/wingpu) |
| `vulkan_freedreno.dll` — Vulkan（Turnip）、`glum_virtio.dll` — OpenGL（Freedreno） | [Droid-VM/mesa](https://github.com/Droid-VM/mesa/tree/wingpu) |
| `clvk_virtio.dll`、`clspv.exe` — OpenCL | [kpet/clvk](https://github.com/kpet/clvk)、[google/clspv](https://github.com/google/clspv) |
| `droidvm_vulkan.dll` — Vulkan ローダー | [KhronosGroup/Vulkan-Loader](https://github.com/KhronosGroup/Vulkan-Loader) |

各ビルドの正確なコミットはリリースノートに書かれます。x64 アプリ用の ARM64EC 版と 32 ビットアプリ用の x86 版も同梱しています。

## ビルド

すべて [`.github/workflows/build.yml`](.github/workflows/build.yml) で行います。Linux（llvm-mingw、Rust nightly、meson）がバイナリを作り、Windows のランナーがカタログ作成（Inf2Cat）、署名（signtool）、インストーラー作成（Inno Setup）を行います。

手元では WSL 2 でビルドできます（[docs/WSL.md](docs/WSL.md)）。

```powershell
.\scripts\local-build.ps1                    # ARM64 カーネルドライバーのみ → out\local-kmd\
.\scripts\local-build.ps1 -Target d3d11 -Pack # D3D11 UMD＋エンコーダー MFT を作り、署名済み zip にする
```

## ライセンス

ドライバーのソースコードは © anonymix007 と DroidVM チーム、**GNU AGPL-3.0** です（[LICENSE](LICENSE) と各ソースリポジトリの README を参照）。このリポジトリのスクリプトも同じ条件で配布します。サードパーティーのコンポーネント（DXVK、vkd3d-proton、Mesa、Vulkan-Loader、clvk）はそれぞれのライセンスに従います。このビルドの販売は禁止です。
