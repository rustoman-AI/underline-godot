# Figure readability trials

Branch `feat/figure-contrast`, not merged. A = thin light outline on every figure, B = figure colour x 0.55.
Each cell: **WCAG ratio** (figure mean vs the wall behind it) / **edge** (brightness step across the outline, 0-255) / **lost** (share of figure pixels within 12/255 of the wall).

## 1920x1080

| room | now | A: rim light | B: darker base |
|---|---|---|---|
| quarters | 1.25 / 2 / 33% | 1.99 / 66 / 17% | 1.14 / 8 / 51% |
| workshop | 1.16 / 2 / 26% | 1.62 / 66 / 14% | 1.32 / 8 / 37% |
| platform | 2.17 / 33 / 20% | 2.56 / 72 / 10% | 1.80 / 29 / 31% |
| hydroponics | 1.39 / 6 / 29% | 2.05 / 62 / 16% | 1.10 / 12 / 41% |
| air_filter | 1.54 / 1 / 27% | 2.06 / 58 / 15% | 1.05 / 8 / 44% |
| generator | 1.50 / 6 / 28% | 2.02 / 60 / 16% | 1.07 / 11 / 37% |
| infirmary | 1.38 / 3 / 25% | 1.77 / 62 / 14% | 1.16 / 8 / 38% |
| meeting_hall | 1.59 / 3 / 28% | 2.12 / 67 / 15% | 1.03 / 8 / 37% |
| radio | 1.48 / 2 / 24% | 1.99 / 65 / 13% | 1.03 / 5 / 56% |
| listening_post | 1.29 / 4 / 28% | 1.76 / 61 / 18% | 1.16 / 10 / 40% |
| listening_post_alt | 1.08 / 6 / 25% | 1.24 / 54 / 14% | 1.58 / 12 / 27% |
| **mean of 11** | **1.44 / 6 / 27%** | **1.93 / 63 / 15%** | **1.22 / 11 / 40%** |

## 1280x720

| room | now | A: rim light | B: darker base |
|---|---|---|---|
| quarters | 1.23 / 2 / 35% | 2.20 / 90 / 15% | 1.14 / 3 / 54% |
| workshop | 1.18 / 1 / 28% | 1.78 / 75 / 14% | 1.28 / 2 / 38% |
| platform | 2.02 / 22 / 21% | 2.56 / 72 / 9% | 1.65 / 19 / 33% |
| hydroponics | 1.40 / 2 / 31% | 2.24 / 68 / 14% | 1.08 / 6 / 43% |
| air_filter | 1.58 / 1 / 29% | 2.23 / 60 / 14% | 1.03 / 7 / 43% |
| generator | 1.41 / 3 / 31% | 2.00 / 62 / 18% | 1.08 / 7 / 38% |
| infirmary | 1.37 / 4 / 26% | 1.89 / 80 / 14% | 1.16 / 2 / 40% |
| meeting_hall | 1.61 / 1 / 28% | 2.28 / 68 / 14% | 1.01 / 5 / 37% |
| radio | 1.50 / 6 / 26% | 2.20 / 76 / 12% | 1.01 / 1 / 55% |
| listening_post | 1.27 / 1 / 29% | 1.94 / 79 / 16% | 1.16 / 6 / 42% |
| listening_post_alt | 1.07 / 2 / 27% | 1.36 / 71 / 13% | 1.55 / 4 / 30% |
| **mean of 11** | **1.42 / 4 / 28%** | **2.06 / 73 / 14%** | **1.20 / 6 / 41%** |

## Outcome

Option A was picked, with a brighter, warmer rim for working figures. The `--fig-style` switch used for this comparison has been removed, so the script here no longer reproduces the three variants.
