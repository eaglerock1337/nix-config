# `ecto-1` — Physical Hardware Handoff for OS Configuration

**Updated:** 2026-12-06  
**System role:** First of four planned short-depth, 1U x86 Kubernetes homelab nodes  
**Intended OS:** NixOS (declarative configuration); exact installation and Kubernetes topology are outside the scope of this hardware inventory.

> **Accuracy rule for Claude:** This document combines the selected build, reported purchases, and an in-progress test fit. Do **not** treat every planned component as electrically installed, detected, or boot-tested. Do **not** silently substitute a different motherboard or storage model. Confirm uncertain details using actual hardware enumeration once the machine boots.

## 1. Selected hardware at a glance

| Subsystem | Model / choice | Quantity | Status and important notes |
|---|---|---:|---|
| Node | `ecto-1` | 1 | First node of four-node Kubernetes build |
| Chassis | **Athena Power RM-1UC138** | 1 | Owned; compact 1U rackmount chassis; physical test fitting underway. User has four cases available for the cluster. |
| Power supply | **Athena Power AP-MFATX50P8** | 1 | Owned; 500 W Flex-ATX, 80 PLUS Silver. Installed in test fit; cabling is tight. |
| Motherboard | **ASRock Rack AM5D4ID-2T/BCM** | 1 | Selected and physically present in test fit. Deep Mini-ITX server board, AM5, IPMI, dual 10GbE. **Not** the similarly named AM5D4ID3-2T/X710 or AM5D4ID2. |
| CPU | **AMD Ryzen 9 9900X** | 1 | Selected; Zen 5, 12 cores / 24 threads, nominal 120 W TDP, AM5. Last reported intent was in-store purchase; final purchase/POST not independently confirmed. |
| CPU cooler | **Dynatron A45** | 1 | Owned; 1U AM5 cooler, listed at 145 W thermal rating. Test fit confirms clearance. |
| Memory | **KLEVV DDR5**, **4 × 16 GB = 64 GB total** | 4 DIMMs | Two kits purchased for **$430 each**. Exact KLEVV SKU, speed, timings, ECC support and effective training speed are not confirmed. Four-slot population is intended. |
| Primary NVMe | **One 2 TB M.2 NVMe SSD** | 1 | Ordered according to Nov. 27 update. Spreadsheet's Standard column names **Samsung 990 EVO Plus 2 TB**, but the user compared alternate models and did not explicitly restate the purchased SKU. **Verify installed model before codifying.** |
| SATA hot-swap cage | **ICY DOCK ExpressCage MB326SP-B** | 1 | Owned; six 2.5-inch SATA hot-swap bays in one 5.25-inch bay; successful mechanical test fit. The discussion calls these SAS/SATA bays, but confirm specific cage/backplane capabilities rather than assuming SAS disks are supported. |
| SAS/SATA host adapter | **LSI-family 8-port SAS controller**, Newegg item **14U-006E-00097** | 1 | Ordered, coming from overseas; two internal SFF-8087 ports intended to support up to eight breakout SATA connections. Exact chipset, firmware mode, PCI IDs and IT-mode status **not yet verified**. Earlier planning called it an LSI 9211-8i, but treat that model as a hypothesis until inspected. |
| PCIe extension | **Flexible PCIe x8 ribbon/extension**, Newegg item **2S7-09HN-018E0** | 1 | Ordered; positions host adapter near/behind drive cage rather than upright in the slot. Check link training, mechanical strain and cable routing. |
| SATA breakout cabling | **10Gtek SFF-8087 → 4× SATA forward breakout** | 2 | Already owned; total eight SATA branches. Additional SFF-8087-related cable(s) ordered for fit/cable management; check actual connectors/direction. |
| Ancillary SSDs | **Silicon Power 2 TB SATA SSD** | 2 planned for Standard tier | Spreadsheet lists 2 × 2 TB for the Standard build. **Not confirmed purchased or installed**; do not assume `/dev/sdX` devices exist. |
| Case fans | **40 mm high-pressure fan(s)**, spreadsheet candidate *X3250 M4 Chassis Fan* 40×40×28 mm | Quantity/configuration still being finalized | Powerful 40 mm fans ordered; front intake improvised, rear 40 mm exhaust planned. The 40×40×28 mm selection appears in spreadsheet; actual received fan IDs and counts need validation. |
| Mounting accessories | Adhesive standoffs and mounting tape | As needed | Ordered for fan/controller relocation; product IDs not established in inventory. |
| Front USB adapter | Internal header-to-case USB adapter | 1 needed | Motherboard internal USB 3 header does not directly match the chassis front USB connector; specific adapter and installation unconfirmed. |

## 2. Motherboard and OS-relevant I/O

**Board:** ASRock Rack **AM5D4ID-2T/BCM** (important suffix: **BCM**).

- **Processor socket:** AM5; Ryzen 9000 series support is expected, but check firmware/BIOS compatibility with Ryzen 9 9900X.
- **Platform/chipset designation:** AMD **X300 / KNOLL3** platform designation, not a typical consumer B650 or X670 chipset. Do not base NixOS driver assumptions on a guessed desktop chipset.
- **Memory:** Four DDR5 UDIMM slots populated with 4 × 16 GB KLEVV; check actual `dmidecode` values for speed and ECC mode. Do not assume ECC is active just because server motherboards may support it.
- **Ethernet:** **2 × 10 GbE** using Broadcom **BCM57416** family, plus dedicated management/IPMI LAN as applicable. Enumerate interface names and PCI identifiers; do not hard-code `eth0`, `enp...`, or assume Intel `ixgbe`/`i40e` drivers. Broadcom interfaces typically require the `bnxt_en` Linux driver, subject to actual PCI enumeration.
- **BMC:** ASPEED **AST2600**, with IPMI/web management. Configure BMC networking and credentials separately from the OS; avoid exposing it to the public internet.
- **Primary PCIe expansion:** PCIe x16 physical slot. An **x8 ribbon riser** carries the LSI-family storage adapter, occupying the main expansion path.
- **NVMe:** On-board **M.2 PCIe 4.0 x4** path for the primary SSD (subject to the actual board/BIOS revision). A Gen5-capable SSD, if used, would negotiate according to the motherboard slot's capabilities.
- **On-board SATA:** This selected board was chosen as a **no-native-SATA** design for the intended storage layout. SATA drives are to be attached to the add-in SAS/SATA HBA, not to assumed onboard SATA ports.
- **USB:** Two rear USB 3.2 Gen 1 Type-A ports and an internal 19-pin USB 3.x header reported in the motherboard review. Front-panel connector adapter may be required.
- **Video/console:** BMC-provided remote console/IPMI likely available; verify usable KVM and BIOS settings during first boot.

**Driver guidance:** Confirm the HBA via `lspci -nnk` rather than assuming `mpt2sas` before seeing its PCI ID. A genuine LSI SAS2008 / 9211-8i IT-mode adapter usually uses the Linux `mpt2sas` driver, but the ordered item has not been verified as that exact hardware.

## 3. Physical layout and cooling decisions

This is a constrained **1U** build and some arrangements are custom rather than stock:

1. **RM-1UC138** chassis with motherboard, **Dynatron A45** cooler and **Athena 500 W Flex-ATX** PSU. RAM and CPU cooler have passed the mechanical clearance check.
2. **ICY DOCK six-bay 2.5-inch cage** occupies the single available 5.25-inch bay. The internal drive bays would interfere with motherboard fit, so do not presume additional internal bays are usable.
3. **HBA via flexible PCIe x8 cable** is planned to lie inside the chassis near/behind the hot-swap bay, keeping the SFF-8087/breakout runs short and preserving the air path.
4. **High-static-pressure 40 mm fans** are expected to provide front-to-back airflow. Additional/relocated front fans are being improvised; two rear 40 mm exhaust positions were discussed, with about **30 mm rear clearance** available.
5. The original chassis **fan power/distribution board** had to be removed from its standard mounting point and is planned for relocation near the drive cage. Molex power is involved; check actual board wiring and fan power requirements.
6. **PSU cable bundle** is dense and may restrict airflow. Cable management is a design priority.
7. **Adhesive standoffs/mounting tape** were purchased for unconventional component/fan mounting. Inspect vibration clearance and service access after assembly.
8. **Case front-panel headers:** USB adapter and power/reset/LED wiring require pinout validation; this is not yet a final verified wiring map.

## 4. Storage intent and implications for NixOS / Kubernetes

- **Primary NVMe (2 TB)**: intended for the NixOS system disk and database workloads. The user explicitly prefers databases on NVMe.
- **SATA SSDs (possibly 2 × 2 TB)**: ancillary/mid-grade capacity for now; they are **planned**, not confirmed present.
- **Six hot-swap 2.5-inch bays**: designed for direct-attached storage via the HBA. Do not assume six populated slots. Eight HBA data lanes do not mean eight disks are fitted.
- **Future bulk-storage NAS**: considered separately, likely 8–12 × 3.5-inch drives, physically outside the 1U nodes. Do **not** configure that NAS as present hardware.
- **Kubernetes storage:** Longhorn persistent volumes planned; media generally single-replica, with dual replicas for higher-value media where warranted. Actual replica counts/StorageClasses should be decided at the cluster level, not inferred from the number of bays.
- **Drive identity:** Use `/dev/disk/by-id/` or disk serials and labels. Never rely on `/dev/sda` ordering across restarts; an add-in HBA may reorder drive enumeration.
- **Boot mode/partition scheme:** No final decision documented here. Do not assume RAID, ZFS, LUKS, filesystem layout, or bootloader preference from the hardware list.

## 5. Post-assembly hardware discovery for Claude

Once `ecto-1` is electrically assembled and has booted a live NixOS/Linux environment, collect:

```bash
uname -a
cat /proc/cpuinfo | grep -m1 'model name'
free -h
sudo dmidecode -t baseboard -t bios -t memory
lspci -nnk
lsusb
lsblk -o NAME,MODEL,SERIAL,SIZE,TRAN,ROTA,TYPE,FSTYPE,MOUNTPOINTS
ls -l /dev/disk/by-id/
sudo smartctl --scan-open  # if smartmontools is available
ip -br link
sudo ethtool -i <actual-10gbe-interface>  # repeat for each identified NIC
sensors  # if lm_sensors available
```

Also validate BMC/IPMI access, fan direction and RPM/temperature behavior at idle and during CPU load, CPU power limits, NVMe thermals, storage-HBA link/firmware mode, and whether all four DIMMs train reliably at their negotiated speed.

## 6. Confirm before generating final declarative config

| Question | Current evidence |
|---|---|
| Exact installed 2 TB NVMe make/model? | Spreadsheet Standard = Samsung 990 EVO Plus 2 TB; separate purchase was reported without precise SKU. |
| HBA precise chipset and IT-mode firmware? | Newegg order 14U-006E-00097; described as LSI-family two-port SFF-8087 controller. |
| SATA SSDs actually installed, number and serials? | Standard spreadsheet budgets 2 × Silicon Power 2 TB; purchase not verified. |
| KLEVV RAM speed / model / ECC operation? | Two kits of 2 × 16 GB purchased for $430 per kit; exact SKU not documented. |
| Final fan models, number and wiring? | High-power 40 mm fans ordered; x3250 M4 40×40×28 mm listed on spreadsheet; final fan topology not confirmed. |
| CPU installation and BIOS/UEFI version? | Ryzen 9 9900X selected; test-fit discussions and purchase plan do not amount to verified POST. |
| Front USB adapter and reset wiring? | Under evaluation during test fit; validate actual connectors. |
| NixOS version, bootloader, encryption and networking design? | Not specified by this physical-hardware handoff. |

## 7. Sources and ordering references

**Primary build spreadsheet:** [2026 Server PC Build, Sheet1, Standard (column H)](https://docs.google.com/spreadsheets/d/1g3TyAr3022W7kPaiR2cAmhi2GX8LHFWTYJqO4guIgN4/edit?gid=0#gid=0). Note: spreadsheet last modified Nov. 25 and does **not** reflect all purchases and subsequent component corrections.

- **Motherboard (selected): ASRock Rack AM5D4ID-2T/BCM.** The spreadsheet links a different **AM5D4ID3-2T/X710**; do not use that listing as the selected board’s product reference. Check the physical board silkscreen for exact revision.
- [CPU — Ryzen 9 9900X](https://www.microcenter.com/product/682198/amd-ryzen-9-9900x-granite-ridge-am5-440ghz-12-core-boxed-processor-heatsink-not-included)
- [CPU cooler — Dynatron A45](https://www.newegg.com/p/3C6-00VS-00080)
- [Chassis — Athena Power RM-1UC138](https://www.newegg.com/black-athena-power-rm-1uc138/p/N82E16811192433)
- [PSU — Athena Power AP-MFATX50P8](https://www.newegg.com/athena-power-ap-mfatx50p8-500w-flex-atx/p/N82E16817338120)
- [Hot-swap cage — ICY DOCK MB326SP-B](https://www.amazon.com/ICY-DOCK-Tool-Less-ExpressCage-MB326SP-B/dp/B01M0BIPYC)
- [Ordered SAS/SATA HBA — Newegg item 14U-006E-00097](https://www.newegg.com/p/14U-006E-00097)
- [Ordered PCIe x8 ribbon — Newegg item 2S7-09HN-018E0](https://www.newegg.com/p/2S7-09HN-018E0)
- [Planned 2 TB SATA SSD — Silicon Power](https://www.newegg.com/silicon-power-2-tb-3d-nand-sata/p/0D9-0021-001A6)
- [Spreadsheet baseline NVMe — Samsung 990 EVO Plus 2 TB](https://www.microcenter.com/product/686633/samsung-990-evo-plus-2tb-samsung-v-nand-tlc-nand-pcie-gen-4-x4-and-pcie-gen-5-x2-nvme-m2-internal-ssd)
- [Spreadsheet 40 mm fan candidate — X3250 M4 Chassis Fan](https://www.newegg.com/p/1YF-00B0-00V70)

**Priority of evidence:** Later explicit physical-build statements supersede earlier candidates in the spreadsheet; purchase intent is not equivalent to detected hardware. This file is intended as a hardware context handoff, **not** a substitute for commissioning-time inventory.
