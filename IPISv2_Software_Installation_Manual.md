# IPISv2 Software Installation Manual (New System Setup Guide)

**Application:** IPISv2 (Integrated Passenger Information System)  
**Publisher:** Vardaan Electronics Industries Pvt Ltd  
**Target Operating System:** Windows 10 / Windows 11 (64-bit / x64)  
**Required Privileges:** Windows Administrator account  

---

## Overview: Installation Sequence

Follow these steps **in exact order** when setting up IPISv2 on a brand-new computer:

1. **Step 1:** Check Prerequisites & System Information (MAC Address, PC Name)
2. **Step 2:** Install Microsoft SQL Server Express & Configure `sa` Login
3. **Step 3:** Install SQL Server Management Studio (SSMS)
4. **Step 4:** Restore the `IPISv2` Database (`.bak` method **or** `.bacpac` method)
5. **Step 5:** Register and Start the Windows Service (`IPIS_SERVICE`)
6. **Step 6:** Install the IPISv2 Application (`IPISv2_Setup.exe`)
7. **Step 7:** Add Documents to the Defined `Docs` Folder
8. **Step 8:** Add Sound Files to the Defined `SOUND` (and `Music`) Folder
9. **Step 9:** Add the License File (`license.dat`)
10. **Step 10:** Final Verification & First Launch

---

## Reference Software Versions

Based on the reference development/deployment environment for this application, use the following versions (or newer compatible versions if instructed by support):

| Component | Version | Notes |
|---|---|---|
| **Database Server** | **Microsoft SQL Server 2019 Express (64-bit)** | Version `15.0.2000.5` (GDR `15.0.2220.5`), Named Instance: `SQLEXPRESS` |
| **Database Management Tool** | **Microsoft SQL Server Management Studio (SSMS) 19.3** | Version `19.3.4.0` |
| **Application Installer** | **IPISv2 (`IPISv2_Setup.exe`)** | Version `1.0.0.6` (Self-contained .NET 8 x64 — no separate .NET download required) |

> **Tip:** To check the installed SQL Server version on any existing PC, open **SSMS**, click **New Query**, and run:
> ```sql
> SELECT @@VERSION;
> ```
> To check the SSMS version, open **SSMS** and click **Help** → **About**.

---

## Step 1: Prepare the PC & Note Required Details

Before installing anything, prepare the following items:

1. **Sign in as Administrator:** Make sure your Windows user account has **Administrator** rights.
2. **Collect Setup Files** (from your installation pendrive/folder):
   - SQL Server Express installer
   - SSMS installer
   - Database backup file (`IPISv2.bak` **or** `IPISv2.bacpac`)
   - Service files folder (containing `IPIS_SERVICES.exe`)
   - Application installer (`IPISv2_Setup.exe`)
   - `Docs` PDF files
   - `SOUND` folder (and `Music` files, if applicable)
   - `license.dat` (issued specifically for this PC's MAC address)
3. **Note the PC's MAC Address** (needed to request `license.dat` from Vardaan Electronics):
   - Make sure the PC's network cable / LAN card (or Wi-Fi adapter) is **enabled** (disabled network cards are hidden from Windows).
   - Press `Win + R`, type `cmd`, and press **Enter**.
   - Type `getmac /v` (or `ipconfig /all`) and press **Enter**.
   - Note down the **Physical Address** (looks like `28-6B-35-0B-7E-6C`). Share this MAC address along with your **Station Name** and **Station Code** with Vardaan Electronics to obtain `license.dat`.

---

## Step 2: Install Microsoft SQL Server Express

SQL Server Express is the database engine that stores all train schedules, station data, boards, logs, and settings.

1. Right-click the **SQL Server 2019 Express (64-bit)** installer and select **Run as administrator**.
2. Choose **Custom** installation (recommended so you can configure Mixed Mode and `sa` password cleanly during setup), or **Basic** (if using Basic, you must enable Mixed Mode and set the `sa` password in SSMS right after installation).
3. On the **Instance Configuration** screen:
   - Select **Named instance** and make sure the name is **`SQLEXPRESS`** (this is mandatory — IPISv2 connects to `<PC_NAME>\SqlExpress`).
4. On the **Server Configuration** screen:
   - Leave SQL Server Database Engine startup type as **Automatic**.
5. On the **Database Engine Configuration** screen *(Very Important)*:
   - Under **Authentication Mode**, select **Mixed Mode (SQL Server authentication and Windows authentication)**.
   - Enter and confirm the password for the **`sa`** (System Administrator) account:
     - **Username:** `sa`
     - **Password:** `sapassword@123`
   - Under **Specify SQL Server administrators**, click **Add Current User** so your Windows account also has admin access.
   - *(Note: IPISv2 connects automatically using User ID `sa` and Password `sapassword@123`. If this password or Mixed Mode is not set, IPISv2 will fail to connect to the database.)*
6. Click **Next** and complete the installation until you see **Succeeded**.

### Enable TCP/IP (Required if using Master & Slave PCs)
If this station has both a **Master PC** and a **Slave PC** syncing data:
1. Open **SQL Server Configuration Manager** from the Start Menu.
2. Expand **SQL Server Network Configuration** → **Protocols for SQLEXPRESS**.
3. Right-click **TCP/IP** and click **Enable**.
4. Expand **SQL Server Services**, right-click **SQL Server (SQLEXPRESS)**, and click **Restart**.
5. Allow SQL Server (TCP port `1433` and UDP port `1434` for SQL Browser) through **Windows Defender Firewall** if connecting over the station network.

---

## Step 3: Install SQL Server Management Studio (SSMS)

SSMS is the graphical tool used to view databases and restore your backup file.

1. Right-click the **SSMS 19.3** installer (`SSMS-Setup-ENU.exe`) and select **Run as administrator**.
2. Click **Install** (default install location is fine).
3. Wait for the progress bars to finish.
4. Click **Close** (or **Restart** if Windows prompts you to reboot).

---

## Step 4: Restore the Database (`IPISv2`)

The database must be named **`IPISv2`**. Depending on the backup file you received, follow **Method A (`.bak`)** or **Method B (`.bacpac`)**.

> **First, open SSMS and connect:**
> 1. Open **Microsoft SQL Server Management Studio 19** from the Start Menu.
> 2. In the **Connect to Server** window:
>    - **Server type:** Database Engine
>    - **Server name:** `<YOUR-PC-NAME>\SQLEXPRESS` (for example, `MASTERPC\SQLEXPRESS`, or `.\SQLEXPRESS`)
>    - **Authentication:** Windows Authentication (or SQL Server Authentication with `sa` / `sapassword@123`)
> 3. Click **Connect**.

---

### Method A: Restore Using a `.bak` File (SQL Backup File)

A `.bak` file is a standard SQL Server full database backup snapshot.

1. **Copy the `.bak` file to a local accessible folder** (for example, `C:\SQLBackup\IPISv2.bak`).  
   *(Why? SQL Server sometimes cannot read files directly from your Desktop or Downloads folder due to Windows folder permissions.)*
2. In SSMS **Object Explorer** (left panel), right-click **Databases** and select **Restore Database...**.
3. Under **Source**, select the **Device** radio button and click the **`...`** (browse) button on the right.
4. In the **Select backup devices** window, click **Add**.
5. Browse to `C:\SQLBackup\IPISv2.bak`, select it, and click **OK**.
6. Click **OK** again to return to the Restore Database screen.
7. Under **Destination**:
   - Ensure **Database** is set to **`IPISv2`**.
8. Under **Backup sets to restore**, verify the **Restore** checkbox is ticked.
9. *(Optional — only if moving from another drive/PC with different folder paths)*: Click **Files** on the left panel and tick **Relocate all files to folder** if SQL Server complains about missing folder paths.
10. Click **OK** at the bottom right.
11. Wait for the message: **"Database 'IPISv2' restored successfully."** and click **OK**.

---

### Method B: Restore Using a `.bacpac` File (Data-tier Application)

A `.bacpac` file (such as `IPISv2.bacpac` included with this project) is a portable package containing both the database structure (tables, stored procedures) and initial data.

1. Place `IPISv2.bacpac` in a simple local folder (for example, `C:\SQLBackup\IPISv2.bacpac`).
2. In SSMS **Object Explorer** (left panel), right-click **Databases** and select **Import Data-tier Application...**.
3. On the **Introduction** screen, click **Next**.
4. On the **Import Settings** screen:
   - Select **Import from local disk**.
   - Click **Browse...**, locate `IPISv2.bacpac`, and click **Open**.
   - Click **Next**.
5. On the **Database Settings** screen:
   - **New database name:** Type **`IPISv2`** *(must be exact)*.
   - Keep the default **Data file path** and **Log file path** (or adjust if your PC stores SQL files on another drive).
   - Click **Next**.
6. On the **Summary** screen, review the settings and click **Finish**.
7. Wait while SSMS creates the database, tables, stored procedures, and imports data.
8. Once every step shows a green checkmark, click **Close**.

---

### Verify Database & `sa` Login (Important!)

After restoring using either Method A or Method B:
1. In SSMS Object Explorer, expand **Databases** → **`IPISv2`** → **Tables** and confirm tables (like `ADMINSETTING`, `LOGINUSER`, `STATION`, `TRAINMASTER`) are visible.
2. Test SQL Server Authentication:
   - In SSMS, click **File** → **Connect Object Explorer...**.
   - Set **Authentication** to **SQL Server Authentication**.
   - **Login:** `sa`
   - **Password:** `sapassword@123`
   - Click **Connect**.
   - If login fails, connect back with Windows Authentication → expand **Security** → **Logins** → right-click **`sa`** → **Properties** → set Password to `sapassword@123` → go to **Status** page → set Login to **Enabled** → click **OK**. Also right-click the Server name at the top of Object Explorer → **Properties** → **Security** → choose **SQL Server and Windows Authentication mode** → **OK** → restart SQL Server (`SQLEXPRESS`).

---

## Step 5: Register the Windows Service (`IPIS_SERVICE`)

IPISv2 relies on a background Windows Service strictly named **`IPIS_SERVICE`** (executable: `IPIS_SERVICES.exe`). When IPISv2 opens, it checks for and automatically starts `IPIS_SERVICE`.

1. **Copy the Service Files:**
   - Create a permanent folder on the PC, for example:  
     `C:\Program Files\Vardaan Electronics Industries Pvt Ltd\IPIS_SERVICE`
   - Copy the entire published service folder (containing `IPIS_SERVICES.exe`, `appsettings.json`, and all `.dll` files) into that folder.
   - If `appsettings.json` contains a database connection string, verify it points to `<YOUR-PC-NAME>\SqlExpress`, database `IPISv2`, user `sa`, password `sapassword@123`.

2. **Open Command Prompt as Administrator:**
   - Click the Windows **Start** button, type `cmd`.
   - Right-click **Command Prompt** and click **Run as administrator**.

3. **Register the Service:**
   Type the following command carefully and press **Enter**:
   ```bat
   sc create IPIS_SERVICE binPath= "C:\Program Files\Vardaan Electronics Industries Pvt Ltd\IPIS_SERVICE\IPIS_SERVICES.exe" start= auto
   ```
   > **CRITICAL RULE:** Notice there **must be a space after `binPath=`** and **a space after `start=`**. Without those spaces, Windows will reject the command.

   You should see: `[SC] CreateService SUCCESS`.

4. **Add a Description (Optional):**
   ```bat
   sc description IPIS_SERVICE "IPISv2 Background API Service"
   ```

5. **Start the Service:**
   ```bat
   sc start IPIS_SERVICE
   ```

6. **Verify in Windows Services:**
   - Press `Win + R`, type `services.msc`, and press **Enter**.
   - Scroll down and find **`IPIS_SERVICE`**.
   - Confirm **Status** is **Running** and **Startup Type** is **Automatic**.

*(If you ever need to remove/re-register the service later, run `sc stop IPIS_SERVICE` followed by `sc delete IPIS_SERVICE` in an Administrator Command Prompt.)*

---

## Step 6: Install the IPISv2 Application

1. Locate **`IPISv2_Setup.exe`**.
2. Right-click **`IPISv2_Setup.exe`** and choose **Run as administrator** (click **Yes** if Windows asks for permission).
3. Follow the installation wizard:
   - Keep the default installation path:  
     **`C:\Program Files\Vardaan Electronics Industries Pvt Ltd\IPISv2`**
   - Click **Next** → **Install** → **Finish**.
4. **What the installer sets up automatically:**
   - Installs all IPISv2 program files (including the built-in .NET 8 runtime).
   - Creates **Desktop** and **Start Menu** shortcuts named **IPISv2**.
   - Creates a Windows Scheduled Task named **`IPISv2 Startup`** so IPISv2 launches automatically 10 seconds after Windows sign-in with administrator permissions (and no UAC pop-up).
5. **Check Station Configuration (`IPISv2.dll.config`):**
   - Open `C:\Program Files\Vardaan Electronics Industries Pvt Ltd\IPISv2\IPISv2.dll.config` in Notepad (run Notepad as Administrator if saving changes to `Program Files`).
   - Update station-specific values if required by your site (for example: `SlaveMachineName` if this is a Master/Slave pair, `TrapNmsIp`, `TrapLocalIp`, `TrapAssetIdMaster`, `TrapAssetIdClient`).
   - Verify `<add key="LicenseFilePath" value="license.dat" />` is present.

---

## Step 7: Add Documents in the Defined Folder (`Docs`)

IPISv2 has an in-built **Help → Documents** viewer that reads PDF manuals from a specific folder inside the installation directory.

1. Open the defined documents folder:
   ```text
   C:\Program Files\Vardaan Electronics Industries Pvt Ltd\IPISv2\Docs
   ```
   *(If the `Docs` folder does not exist yet, create a new folder named `Docs` inside `IPISv2`.)*

2. Copy the official PDF manuals into this `Docs` folder.

   > **Important:** The application's Help screen only lists the following **exact PDF filenames** (and ignores empty 0-byte files or `.docx` files):
   > - `User Manual.pdf`
   > - `Troubleshoting manaul_Final.pdf` *(keep this exact spelling)*
   > - `Specification Docs.pdf`
   > - `Do's_and_Dont's.pdf`
   > - `Pre_Commissioning_Checklist.pdf`
   > - `Operating & Troubleshooting Manual.pdf`
   > - `Installation And Maintanance Manual.pdf` *(keep this exact spelling)*

3. Ensure `Backwardcompatibility.txt` is also inside this `Docs` folder (created automatically or kept from the installer/Docs package).

---

## Step 8: Add Sound Files (`SOUND` and `Music` Folders)

Train announcements, coach guidance announcements, and background music will not play unless the audio files are placed in the exact folders the application expects.

1. Open the installation folder:
   ```text
   C:\Program Files\Vardaan Electronics Industries Pvt Ltd\IPISv2
   ```

2. **Copy the `SOUND` folder:**
   - Copy your entire **`SOUND`** folder directly into `C:\Program Files\Vardaan Electronics Industries Pvt Ltd\IPISv2\` so the resulting path is:
     ```text
     C:\Program Files\Vardaan Electronics Industries Pvt Ltd\IPISv2\SOUND
     ```
   - Verify the following subfolders exist inside `SOUND` (keeping their exact folder names and `.wav` files):
     - `SOUND\TRAIN\ENGLISH\` (`HOUR`, `MINUTE`, `PLATFORM`, `SPEECH`, `STATION`, `TRAINNUMBER`, `TRAINROUTE`)
     - `SOUND\TRAIN\HINDI\`
     - `SOUND\TRAIN\REGIONAL\`
     - `SOUND\COACH\`
     - `SOUND\COACH_NUMBER\`
     - `SOUND\MESSAGE\` (`ENGLISH`, `HINDI`, `REGIONAL`)
     - `SOUND\MUSIC\`

3. **Copy Background Music Files (if used in PA / Music screen):**
   - Copy `.mp3` / `.wav` music files into:
     ```text
     C:\Program Files\Vardaan Electronics Industries Pvt Ltd\IPISv2\Music
     ```
   - *(Note: User-recorded announcements are automatically stored by the app in `...\IPISv2\Recordings`.)*

---

## Step 9: Add the License File (`license.dat`)

IPISv2 **will not start** without a valid `license.dat` file.

### How the License Works (Simple Explanation)
- `license.dat` is digitally signed by **Vardaan Electronics** so it cannot be edited or forged.
- It is locked to the **MAC address** (hardware network address) of at least one **enabled** network card (LAN or Wi-Fi) on your computer, and contains your station's **Station Name** and **Station Code**.
- If you move the software to another PC, or replace the network card, you need a new `license.dat` from Vardaan Electronics.

### How to Install `license.dat`
1. Obtain the `license.dat` file generated for **this PC's MAC address** from Vardaan Electronics.
2. Copy `license.dat` directly into the main IPISv2 application folder (right next to `IPISv2.exe`):
   ```text
   C:\Program Files\Vardaan Electronics Industries Pvt Ltd\IPISv2\license.dat
   ```
3. **Do not rename or edit** `license.dat` in Notepad — any change invalidates the signature.
4. Make sure the licensed network adapter (Ethernet/Wi-Fi) stays **Enabled** in Windows **Network Connections** (`ncpa.cpl`).

---

## Step 10: Final Verification & First Launch

Before handing the system over, verify every item in this checklist:

- [ ] **SQL Server (`SQLEXPRESS`)** is **Running** in `services.msc`, Mixed Mode is enabled, and `sa` login works with password `sapassword@123`.
- [ ] **Database `IPISv2`** appears in SSMS with all tables and stored procedures restored.
- [ ] **Windows Service `IPIS_SERVICE`** is registered, set to **Automatic**, and **Running** in `services.msc`.
- [ ] **Application** is installed at `C:\Program Files\Vardaan Electronics Industries Pvt Ltd\IPISv2\IPISv2.exe`.
- [ ] **Documents** (PDFs with exact approved filenames) are inside `...\IPISv2\Docs\`.
- [ ] **Sound Files** are inside `...\IPISv2\SOUND\` (and `...\IPISv2\Music\` if used).
- [ ] **License File** (`license.dat`) is inside `...\IPISv2\license.dat` and the PC's network card is enabled.

### Launch the Application
1. Double-click the **IPISv2** shortcut on the Desktop (click **Yes** on the Windows Administrator UAC prompt).
2. If the license is valid, the **Login** screen will appear.
3. Log in with your station operator/admin credentials.
4. Confirm:
   - Dashboard loads without database errors.
   - **Help → Documents** displays the PDF manuals from the `Docs` folder.
   - Speakers are connected and test announcement audio plays properly from the `SOUND` folder.

---

## Common Issues & Quick Troubleshooting

| Problem | Likely Cause | How to Fix |
|---|---|---|
| **"IPISv2 cannot start because the license is missing or invalid"** | `license.dat` is missing, in the wrong folder, altered, or the PC's MAC address doesn't match / network card is disabled. | Ensure `license.dat` is in `C:\Program Files\Vardaan Electronics Industries Pvt Ltd\IPISv2\`, check that Ethernet/Wi-Fi is enabled, and check `logs\LICENSE\yyyy-MM-dd.log` for the detected MAC addresses. |
| **Login fails / SQL connection error** | SQL Express service stopped, instance is not named `SQLEXPRESS`, Mixed Mode is off, or `sa` password is not `sapassword@123`. | Open `services.msc` and start **SQL Server (SQLEXPRESS)**. In SSMS, verify Mixed Mode and `sa` password = `sapassword@123`. |
| **API / `IPIS_SERVICE` not running** | Service wasn't registered, wrong `binPath`, or missing space after `binPath=` in `sc create`. | Open `services.msc`, check `IPIS_SERVICE`. If missing, repeat Step 5 carefully. |
| **Documents missing in Help screen** | PDFs are in the wrong folder, empty (0 KB), `.docx` instead of `.pdf`, or filenames don't match the approved list. | Place non-empty `.pdf` files in `...\IPISv2\Docs\` using the exact filenames listed in Step 7. |
| **No announcement audio** | `SOUND` folder missing or copied as `SOUND\SOUND\...` (double folder), or Windows audio device muted/unplugged. | Verify `...\IPISv2\SOUND\TRAIN\...` exists directly under the `IPISv2` folder and speakers are connected/unmuted. |
