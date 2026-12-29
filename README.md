# Thomson TV Debloat

Disable bloatware and replace the ad-filled home screen on a Thomson Android TV, over ADB from a Windows PC. No root and no custom ROM.

> **Tested on one TV only.** The scripts stop on other ROMs unless you use `-Force`. Use this at your own risk. This project is not affiliated with Thomson, Cultraview, Zeasn, Google or Netflix.

![Before: the Thomson home screen behind the About window. After: LTvLauncher showing only installed apps.](images/before-after.png)

*Before: the stock home screen, partly covered by the About window, with location details hidden. After: LTvLauncher, with VLC and Netflix also removed.*

## Tested on

| | |
|---|---|
| ROM | `CV960XH_A50_SmartTV-V20190905` |
| Android | 7.1.2 |
| CPU | Cortex-A53, 4 cores (32-bit apps) |
| RAM / storage | 1 GB / 8 GB |

Check yours on the TV under **Settings > About**.

## What it does

- Asks before each change, and tells you what you lose.
- **Disables** apps. It does not delete them, so you can turn them back on.
- Replaces the stock home screen only if [LTvLauncher](https://github.com/LeanBitLab/LtvLauncher) is installed and the Home button opens it. If that check fails, it puts the old one back.

| App | Package | You lose |
|---|---|---|
| ad.socketserver | `com.ad.socketserver` | Nothing noticed in testing |
| Zeasn general service | `com.zeasn.services.general` | Possibly some store features |
| Zeasn app store | `cn.zeasn.cultraview950x.vstoresubclient.cetus1a` | That store, not Google Play |
| Google Search | `com.google.android.googlequicksearchbox` | Google and voice search |
| Sound Recorder | `com.android.soundrecorder` | Sound recording |
| Photo Table | `com.android.dreams.phototable` | That screensaver |
| Netflix (only with `-IncludeOptional`) | `com.netflix.mediaclient` | Netflix |
| Thomson home screen | `cn.cultraview.launcher.technical.amlogaic950X.cetus1a` | The stock home screen and its ads |

`com.ad.socketserver` is *probably* ad-related, going by its name. I have not analysed it, and I am not claiming it is malware.

## Results

- The home screen has no ads, and the changes survived a restart.
- **Do not expect a faster TV.** Free memory did not clearly improve.
- Ads inside apps, including YouTube, are not affected.

## How to use it

### 1. Get ready

1. Install Google's [Platform Tools](https://developer.android.com/tools/releases/platform-tools) and make sure `adb` is in your PATH.
2. Connect the PC and the TV to the same network.
3. Find the TV's IP address in its network settings. The examples use `192.168.1.50`.

### 2. Check that ADB is on

```powershell
Test-NetConnection 192.168.1.50 -Port 5555
```

On the tested TV, ADB was already on, so this showed `TcpTestSucceeded : True`. If yours says `False`, turn on USB debugging in Developer options.

### 3. Approve your PC

```powershell
adb connect 192.168.1.50:5555
```

Accept the debugging prompt on the TV.

### 4. Install the new home screen

Download the `armeabi-v7a` APK from the [LTvLauncher releases](https://github.com/LeanBitLab/LtvLauncher/releases), then install it:

```powershell
adb -s 192.168.1.50:5555 install .\LTvLauncher-armeabi-v7a-release.apk
```

Open it on the TV. Check the remote, HDMI, TV channels and Settings before you go on.

### 5. Preview, then run

```powershell
.\debloat.ps1 -Ip 192.168.1.50 -DryRun
```

```powershell
.\debloat.ps1 -Ip 192.168.1.50
```

If Windows blocks the scripts, read them first, then allow them for this window only:

```powershell
Set-ExecutionPolicy -Scope Process Bypass
```

Restart the TV afterwards and check that everything still works.

## Undo

Everything in the list:

```powershell
.\restore.ps1 -Ip 192.168.1.50
```

One app:

```powershell
.\restore.ps1 -Ip 192.168.1.50 -Only com.netflix.mediaclient
```

This turns on every app in the list, including any you had disabled yourself. It does not uninstall LTvLauncher.

## Safety notes

- Do not disable packages you do not recognise, especially TV input, settings, network or system packages.
- Avoid the factory/service menu. Wrong panel settings can leave you with a black screen.
- ADB lets a connected PC control the TV. Reject any debugging prompt you did not trigger, and turn ADB off when you finish if your TV lets you.

## License

[MIT](LICENSE)
