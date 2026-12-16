# Nannos hardware

## Prototype (now): off-the-shelf board

The firmware targets the **Waveshare ESP32-S3-Touch-AMOLED-1.75**, so the electronics need no soldering:

| Part | Notes |
|---|---|
| Waveshare ESP32-S3-Touch-AMOLED-1.75 | ESP32-S3R8 (8 MB PSRAM), 16 MB flash, 1.75″ 466×466 AMOLED (CO5300, QSPI), CST9217 touch, QMI8658 IMU, AXP2101 PMU, ES8311 codec + NS4150B amp, ES7210 dual mic, PCF85063 RTC, microSD |
| 3.7 V Li-Po, 1000 mAh, 803040, MX1.25 2-pin | Optional battery |
| Small 8 Ω 1 W speaker (e.g. 2030 cavity speaker) | Chirps and sounds |
| Copper tape pad + wire to GPIO16 | Optional "pet my head" sensor (capacitive) |
| 3D-printed shell (head, body, arms, feet) | Matte PLA, printed in the customer's colours |
| Fabric outfits / printed accessories | Hoodie, tee, scarf, overalls, hats, hair |

Pin map: `firmware/src/config.h`.

## Production (later): custom PCB

When volumes justify it, replace the dev board with a round PCB behind the display. Suggested block diagram:

```
USB-C ─┬─ AXP2101 PMU ── Li-Po 1000 mAh
       │      │
       │      ├─ 3V3 ── ESP32-S3-WROOM-1-N16R8 ── QSPI ── 1.75″ AMOLED (CO5300) + CST9217 touch (FPC)
       │      │                   ├─ I2C ── QMI8658 IMU, PCF85063 RTC (optional)
       │      │                   ├─ I2S ── MAX98357A (or ES8311+NS4150B) ── speaker
       │      │                   ├─ GPIO ── capacitive head pad, status LED
       └─ ESD (USBLC6-2) ── native USB D+/D− (flashing + CDC logs)
```

Design notes:
- Keep the same pin assignments as the prototype where possible, so only `config.h` changes.
- Use the WROOM module (pre-certified antenna) to simplify FCC/CE; keep the antenna edge clear of the battery and metal.
- Add a hardware power button on an AXP2101 PWRON input and a BOOT button reachable through a pinhole.
- Board outline: round, about 45 mm, mounted behind the display; battery sits in the body.

## Status

- Firmware: written, **not yet compiled or tested on hardware**. Touch (CST9217) and IMU register setup in `firmware/src/sensors.cpp` were written from the datasheets and need checking on a real board.
- PCB: block diagram only. A KiCad schematic is the next step once the prototype is validated.
