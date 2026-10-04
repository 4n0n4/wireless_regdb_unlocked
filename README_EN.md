# wireless_regdb_unlocked (OpenWrt)

[Language: RU](README.md)

Modified wireless-regdb regulatory database based on [wireless-regdb](https://kernel.org/pub/software/network/wireless-regdb/).

Purpose: generate a custom *unsigned* `regulatory.db` with relaxed restrictions for use in OpenWrt. A built-in frequency profile can be selected during the build, custom profiles can be added, and, if needed, a profile can be applied only to selected countries.

A special **no-modification mode** is also available to generate an *original* `regulatory.db` from the current upstream `wireless-regdb` data.

> **⚠️ WARNING**
>
> This project intentionally creates a common regulatory profile with relaxed frequency, channel-width and EIRP/power restrictions and without the usual regulatory flags.
>
> The presence of a frequency or power level in the generated database **does not constitute authorization to use it**. Using this database may violate local law and cause harmful interference to other radio systems. Use it only in a controlled test/lab environment. The user is solely responsible for legal compliance and for all consequences of its use.

---

## Quick start

### Building a modified `regulatory.db` (default mode)

Build with the default `extended` preset for all countries:

```bash
git clone https://github.com/4n0n4/wireless_regdb_unlocked.git
cd wireless_regdb_unlocked
chmod +x run.sh
./run.sh
```

Build with an explicitly selected preset:

```bash
./run.sh full
./run.sh extended
./run.sh mini
```

Build with a preset applied only to selected countries (comma-separated country codes, no spaces):

```bash
# Extended profile applied only to RU and JP
./run.sh extended RU,JP

# Mini profile applied only to 00 (world), RU, and JP
./run.sh mini 00,RU,JP
```

If the second argument (country list) is not specified, the selected preset is applied to **all countries**, as before.

### Building an *original* (unmodified) `regulatory.db`

To generate a binary `regulatory.db` from the *unmodified* upstream `db.txt.orig` (fresh wireless-regdb from kernel.org), use the special mode:

```bash
./run.sh original
```

In this mode:

- `db.txt.orig` is updated via `update_regdb.sh`;
- `db_txt_modificator.py` is **not** used;
- the original `db.txt.orig` is simply copied to `db.txt`;
- an *original* unsigned `regulatory.db` is then built from it.

This mode is useful when you want a current `regulatory.db` without relaxed limits, but in an OpenWrt-compatible unsigned format.

---

Then place `regulatory.db` into `/lib/firmware/regulatory.db` in your OpenWrt build and fully reboot the router to load the new regulatory database.

After replacing `regulatory.db`, perform a **full router reboot**. Restarting Wi-Fi or network services alone may not be sufficient because the regulatory database is loaded by the kernel and the `cfg80211` subsystem.

After rebooting, you can inspect the active regulatory rules with:

```bash
iw reg get
```

In modification mode (any preset except `original`), the `run.sh` script executes:

```bash
bash update_regdb.sh
python3 db_txt_modificator.py db.txt.orig db.txt <preset> [countries]
python3 db2fw.py regulatory.db db.txt
```

In `original` mode it executes:

```bash
bash update_regdb.sh
cp db.txt.orig db.txt
python3 db2fw.py regulatory.db db.txt
```

- The `<preset>` argument is optional. If it is omitted or empty, the `extended` preset is used.
- The `[countries]` argument is optional. If it is omitted or empty, the preset is applied to **all** countries.
  If it is specified, the preset is applied only to the listed country codes (for example: `RU`, `JP`, `00`); all other `country` entries remain unchanged.
- If the first argument is the keyword `original`, no modification is performed and the original upstream `db.txt.orig` is used.

As a result, a new `regulatory.db` appears in the repository root.

---

## Presets

The project includes three built-in presets:

- **`full`** - full experimental profile containing all bands added by the project, including rare and specialized bands;
- **`extended`** - extended profile for commercially produced and widely available hardware; used by default;
- **`mini`** - minimal profile containing the main conventional Wi-Fi bands.

Additionally, a special mode is available:

- **`original`** - special mode where presets are *not* applied, `db.txt` is **not** modified, and an original `regulatory.db` is built directly from `db.txt.orig`.

Select a preset by passing its name as the first argument to `run.sh`:

```bash
./run.sh full
./run.sh extended
./run.sh mini
```

With explicit country selection:

```bash
./run.sh extended RU,JP
./run.sh full 00,RU,JP
```

No-modification mode:

```bash
./run.sh original
```

Running the script without arguments selects `extended` for all countries:

```bash
./run.sh
```

To display the available presets:

```bash
python3 db_txt_modificator.py --list-presets
```

The shorter alias is also supported:

```bash
python3 db_txt_modificator.py --list
```

To display usage information:

```bash
python3 db_txt_modificator.py --help
```

The modifier can also be called directly:

```bash
python3 db_txt_modificator.py db.txt.orig db.txt full
python3 db_txt_modificator.py db.txt.orig db.txt extended
python3 db_txt_modificator.py db.txt.orig db.txt mini
```

Direct usage with a preset applied only to selected countries:

```bash
# Extended profile only for RU
python3 db_txt_modificator.py db.txt.orig db.txt extended RU

# Full profile only for 00 and JP
python3 db_txt_modificator.py db.txt.orig db.txt full 00,JP
```

If the fourth argument (country list) is not specified, the preset is applied to all countries.

### Custom presets

Custom profiles can be added to the `PRESETS` dictionary in `db_txt_modificator.py`.

To add a custom preset:

1. Add a new entry with a unique name to `PRESETS`.
2. Add the required `wireless-regdb` rules to that entry.
3. Run the build with the new preset name:

```bash
./run.sh mypreset
```

Optionally, you can also restrict the preset to specific countries:

```bash
./run.sh mypreset RU,JP
```

Example:

```python
PRESETS = {
    # Built-in presets...

    "mypreset": [
        "    (2400 - 2483.5 @ 40), (36)",
        "    (5150 - 5350 @ 160), (36)",
    ],
}
```

If preset descriptions used by `--list-presets` are stored separately in the script, add the custom preset name and its short description there as well.

---

## Frequency profiles and parameters

The available bands depend on the selected preset. The complete experimental `full` profile is shown below.

> **ℹ️ IMPORTANT: hardware support**
>
> **A band being present in `wireless-regdb` does not mean that it will become available on every router.**
>
> `regdb` only tells the kernel and driver which frequencies, channel widths and power levels may be used. Actual availability depends on the radio chipset, RF front end, calibration data, EEPROM/NVRAM, board design, antennas, firmware and driver. Most consumer routers will continue to expose only their normally supported bands and channels.
>
> In particular, the Sub-GHz/HaLow, 3.65 GHz, 4.9–5.1 GHz, 45 GHz and 60 GHz bands require specialized hardware. Modifying `regdb` cannot add a missing radio chain or bypass hardware, calibration, firmware or driver limitations.

Raw `wireless-regdb` rules for the `full` preset:

```text
#root@OpenWrt:~# iw reg get
global
country 00: DFS-UNSET
  (755 - 928 @ 16), (N/A, 36), (N/A)        # Regional Sub-GHz/802.11ah ranges; channel numbering varies by implementation
  (2400 - 2483 @ 40), (N/A, 36), (N/A)      # 1-13 (2.4 GHz, 802.11b/g/n/ax/be)
  (2474 - 2494 @ 20), (N/A, 36), (N/A)      # 14 (2.4 GHz, 802.11b)
  (3655 - 3695 @ 40), (N/A, 36), (N/A)      # 131-138 (3.65 GHz, 802.11y)
  (4910 - 4990 @ 40), (N/A, 36), (N/A)      # 184-196, 191/195, 21/25 (4.9 GHz, JP/US public safety)
  (5030 - 5090 @ 40), (N/A, 36), (N/A)      # 8/12/16 (5.0 GHz, 802.11j, now revoked in JP)
  (5150 - 5350 @ 160), (N/A, 36), (N/A)     # 36-64 (5 GHz, 802.11a/h/n/ac/ax/be)
  (5350 - 5470 @ 80), (N/A, 36), (N/A)      # Gap between ch. 64 and 100; U-NII-2B; no standard 20 MHz Wi-Fi channels
  (5470 - 5730 @ 160), (N/A, 36), (N/A)     # 100-144 (5 GHz, 802.11a/h/n/ac/ax/be)
  (5730 - 5895 @ 160), (N/A, 36), (N/A)     # 149-177 (5 GHz, 802.11a/h/n/ac/ax/be)
  (5850 - 5925 @ 20), (N/A, 36), (N/A)      # 172-196 (5.9 GHz, ITS/802.11p/OCB)
  (5925 - 7125 @ 320), (N/A, 36), (N/A)     # 1-233 (6 GHz, 802.11ax/be)
  (42390 - 48330 @ 1080), (N/A, 44), (N/A)  # 1-15 (45 GHz, 802.11aj; 540 MHz and 1.08 GHz channels)
  (57000 - 71000 @ 2160), (N/A, 44), (N/A)  # 1-6 (60 GHz, 802.11ad/aj/ay; 2.16 GHz DMG channels)
```

The `extended` and `mini` presets use reduced rule sets. The rules selected during the build can be inspected in the generated `db.txt`. After installation and reboot, the active rules can be inspected with:

```bash
iw reg get
```

### Band details

The bands below describe the complete experimental `full` preset. The `extended` and `mini` presets contain only a subset of them.

- **Sub‑GHz, including 802.11ah (755-928 MHz)**
  - The project rule defines a single continuous **755-928 MHz** range covering several regional 802.11ah (Wi‑Fi HaLow) frequency plans.
  - In actual regulatory plans, this is not one continuous band: permitted frequency blocks, channel numbers and center frequencies vary by region.
  - There is no single channel plan for the entire 755-928 MHz range. Available frequencies and channel widths depend on the radio chipset, firmware, driver and supported regional plan.
  - Maximum width: **16 MHz**
  - Maximum EIRP: **36 dBm**
  - A dedicated Sub‑GHz/802.11ah radio is required. Ordinary 2.4/5/6 GHz Wi‑Fi chipsets do not support this range.
  - This rule does not add support for LoRa/LoRaWAN or other Sub‑GHz technologies, which normally use their own hardware, drivers and frequency configuration mechanisms.

- **2.4 GHz**
  - **2400-2483.5 MHz** - channels **1-13**, up to **40 MHz** (in the `iw` output, 2483.5 is shown as 2483)
  - **2474-2494 MHz** - channel **14**, up to **20 MHz**
  - Maximum EIRP: **36 dBm**
  - The rule does not override limitations imposed by the wireless standard or driver. In common implementations, channel 14 is available only in compatible modes, usually 802.11b.

- **3.65 GHz/802.11y (3655-3695 MHz)**
  - A specialized band associated with 802.11y implementations and broadband access systems.
  - It approximately covers channels **131-138** in the relevant channel-numbering plans.
  - Maximum width: **40 MHz**
  - Maximum EIRP: **36 dBm**
  - Explicit support from the radio chipset, firmware and driver is required.

- **4.9 GHz (4910-4990 MHz)**
  - A specialized band used, among other things, by public-safety systems and some regional WLAN variants.
  - Depending on the regulatory class, channel numbers may include **184-196** or use other numbering schemes.
  - Maximum width: **40 MHz**
  - Maximum EIRP: **36 dBm**
  - Most consumer routers cannot use this band because of RF, calibration, firmware or driver limitations.

- **5.0 GHz/802.11j (5030-5090 MHz)**
  - A specialized range historically used by some 802.11j implementations.
  - Possible channel numbers in the corresponding plan include **8, 12 and 16**.
  - Maximum width: **40 MHz**
  - Maximum EIRP: **36 dBm**
  - Support is uncommon and depends on the specific hardware, firmware and driver.

- **5 GHz and 5.9 GHz (5150-5925 MHz)**
  - The full profile is divided into several blocks:
    - **5150-5350 MHz** - up to **160 MHz**, including the common lower-band channels **36-64**
    - **5350-5470 MHz** - up to **80 MHz**; an intermediate U-NII-2B range between standard channels **64** and **100**, containing no normally assigned 20 MHz Wi-Fi channels and unsupported by most consumer devices
    - **5470-5730 MHz** - up to **160 MHz**, including channels **100-144**
    - **5730-5895 MHz** - up to **160 MHz**, covering upper channels **149-177**
    - **5850-5925 MHz** - up to **20 MHz**, covering channels **172-196** in the 5.9 GHz/ITS spectrum
  - Maximum EIRP: **36 dBm**
  - 80, 80+80, and 160 MHz operation is available only when supported by the chipset and driver.
  - The **5350-5470 MHz** and **5850-5925 MHz** blocks are normally not fully supported by consumer Wi-Fi hardware, even when listed in `regdb`.

- **6 GHz/Wi‑Fi 6E and Wi‑Fi 7 (5925-7125 MHz)**
  - Full frequency range: **5925-7125 MHz**
  - 20 MHz channels: **1, 5, 9, …, 229, 233**
  - Wi‑Fi 6E/802.11ax: channel widths up to **160 MHz**
  - Wi‑Fi 7/802.11be: channel widths up to **320 MHz**
  - Maximum EIRP: **36 dBm**
  - Availability of the full band and 320 MHz operation depends on the radio generation, firmware and driver.

- **45 GHz/802.11aj (42.39-48.33 GHz)**
  - A millimeter-wave band used by specialized 802.11aj implementations.
  - In the WiGig profile, channels 1–10 use **540 MHz** bandwidth, and channels 11–15 use **1.08 GHz** bandwidth.
  - Maximum width: **1080 MHz**
  - Maximum EIRP: **44 dBm**
  - Specialized mmWave hardware is required; ordinary Wi-Fi radios do not support this band.

- **60 GHz/802.11ad, 802.11aj and 802.11ay (57–71 GHz)**
  - Millimeter-wave frequency range: **57000–71000 MHz**
  - The basic DMG plan includes channels **1–6** with a width of **2.16 GHz**.
  - 802.11ay also defines extended EDMG configurations and channel bonding; availability depends on the hardware and implementation.
  - Maximum width: **2160 MHz**
  - Maximum EIRP: **44 dBm**
  - A dedicated 60 GHz radio and antenna system are required.

### What the profiles change

For the bands included in the selected preset, the project defines its chosen maximum channel widths and EIRP values. A single rule set from the selected preset is used for all countries (or only for the selected countries, if a country list is provided), without the usual country-specific differences.

Removed or not specified:

- per-country profile differences;
- indoor/outdoor restrictions;
- DFS and TPC flags;
- other `wireless-regdb` regulatory flags.

The selected profile does **not** remove:

- radio chipset and RF front-end limitations;
- EEPROM, NVRAM and calibration restrictions;
- firmware and driver restrictions;
- wireless-standard and operating-mode limitations;
- legal requirements in the country where the device is operated.

`original` mode applies **none** of these changes - it simply rebuilds the upstream `db.txt.orig` into a binary `regulatory.db` in an OpenWrt-compatible unsigned format.

---

## Channel 14 specifics (2.4 GHz)

Channel 14 support follows the standard: 802.11b only, 20 MHz channel width.

Requirements:

- mode: **802.11b/Legacy with 802.11b rates enabled**;
- width: **20 MHz**.

In LuCI/Wi-Fi settings:

1. Enable:

   > **Allow legacy 802.11b rates**

2. Disable:

   > **Force 40MHz mode**

The nominal PHY rate on channel 14 is limited to 802.11b rates of up to 11 Mbit/s; actual usable throughput will be lower.

---

## Repository contents

- **`regulatory.db`** - rebuilt binary DB file, overwritten by the scripts.
- **`db.txt.orig`** - original wireless-regdb text dump, which may be automatically updated from [wireless-regdb](https://kernel.org/pub/software/network/wireless-regdb/).
- **`db.txt`** - modified dump, generated automatically and overwritten (in `original` mode it is identical to `db.txt.orig`).
- **`db_txt_modificator.py`** - `db.txt` modifier:
  - removes comments;
  - accepts an optional third argument containing the preset name;
  - uses `extended` when no preset is specified;
  - accepts an optional fourth argument containing a comma-separated list of country codes (`RU`, `JP`, `00`, etc.); when omitted, the preset is applied to all countries;
  - for the selected countries (`country XX:`) inserts a unified set of frequency and power rules from the chosen preset;
  - when a country filter is present, leaves all other `country` blocks unchanged;
  - can display the list of available presets;
  - preserves the `wmmrule ETSI:` block without comments.
- **`dbparse.py`** - text `db.txt` parser from upstream wireless-regdb.
- **`db2fw.py`** - modified `regulatory.db` builder:
  - removes the dependency on the signing/crypto library;
  - creates an *unsigned* `regulatory.db` compatible with OpenWrt;
  - uses the standard `regulatory.db` structure without a signature field.
- **`run.sh`** - wrapper for the complete workflow:
  - accepts as first argument either a preset name (`full`, `extended`, `mini`, or custom) or the special keyword `original`;
  - when the first argument is missing or empty, uses the `extended` preset;
  - accepts an optional second argument: comma-separated list of countries (`RU`, `JP`, `00`); used only with preset modes;
  - updates the source database through `update_regdb.sh`;
  - in preset modes: generates a modified `db.txt` and builds `regulatory.db`;
  - in `original` mode: does not modify `db.txt`, copies `db.txt.orig` to `db.txt` and builds an original `regulatory.db`.
- **`update_regdb.sh`** - source DB update script:
  - downloads a fresh `db.txt.orig` from [wireless-regdb](https://kernel.org/pub/software/network/wireless-regdb/) when needed;
  - updates the `version` file with information about the source version used.
- **`version`** - text file containing the version and date of the wireless-regdb snapshot used as `db.txt.orig`.

---

## How it works

1. `db.txt.orig`, a dump of the standard regulatory database, is used as input. When `run.sh` is called, it may be automatically updated through `update_regdb.sh`.
2. `run.sh`:
   - takes as its first argument either a preset name (`full`, `extended`, `mini`, or custom) or the special keyword `original`;
   - if the first argument is missing or empty, `extended` is selected;
   - takes an optional second argument containing a comma-separated list of country codes (`RU`, `JP`, `00`) - only in preset modes.
3. In preset modes (`full`, `extended`, `mini`, custom):
   - `db_txt_modificator.py` selects the requested preset;
   - if no country list is provided, it keeps only the `country CC:` header for each country and inserts the preset’s bands and power levels (one common profile for all countries);
   - if a country list is provided, it replaces the contents only for the listed countries and leaves the remaining `country` entries unchanged;
   - it produces a modified `db.txt`.
4. In `original` mode:
   - `db_txt_modificator.py` is not called;
   - `db.txt.orig` is copied to `db.txt` unchanged;
   - the unmodified upstream `db.txt` is then used as input.
5. `db2fw.py`:
   - parses the (modified or original) `db.txt`;
   - builds an unsigned binary `regulatory.db` compatible with OpenWrt.

---

## Requirements

- Python 3, tested with Python 3.x;
- standard Linux environment: bash and coreutils;
- curl.

No additional Python packages installed through `pip` are required.

---

## Scope and limitations

- The project targets OpenWrt, where `regulatory.db` signature verification is disabled.
- On systems where signature verification is mandatory, this file will not work without:
  - a kernel patch; or
  - a custom signing infrastructure and support for the corresponding key in the kernel.

---

## License

See [LICENSE](LICENSE).

