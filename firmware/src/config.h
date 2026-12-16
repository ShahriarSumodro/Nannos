#pragma once
// Pin map for Waveshare ESP32-S3-Touch-AMOLED-1.75 (source: the board's HARDWARE_REFERENCE.md).
// When Nannos gets its own PCB (see hardware/README.md), only this file should change.

// Display: CO5300 AMOLED, 466x466, QSPI
#define LCD_CS 12
#define LCD_SCLK 38
#define LCD_SIO0 4
#define LCD_SIO1 5
#define LCD_SIO2 6
#define LCD_SIO3 7
#define LCD_RST 39
#define LCD_TE 13
#define LCD_W 466
#define LCD_H 466
// CO5300 panels often need a column offset; adjust if the image is shifted (try 0 or 6).
#define LCD_COL_OFFSET 6

// Shared I2C bus
#define I2C_SDA 15
#define I2C_SCL 14
#define TOUCH_ADDR 0x5A   // CST9217
#define TOUCH_INT 11
#define TOUCH_RST 40
#define IMU_ADDR 0x6B     // QMI8658
#define PMU_ADDR 0x34     // AXP2101

// Audio (ES8311 + NS4150B amp) — used for chirps in a later firmware version
#define I2S_MCLK 42
#define I2S_BCLK 9
#define I2S_LRCK 45
#define I2S_DOUT 8
#define PA_EN 46

// Optional head-touch pad on the expansion header (capacitive, ESP32-S3 touch pin)
#define HEAD_TOUCH_PIN 16  // GPIO16 = T16? — verify on your build; set -1 to disable
