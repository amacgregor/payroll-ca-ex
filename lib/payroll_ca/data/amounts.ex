defmodule PayrollCa.Data.Amounts do
  @moduledoc false
  # Written by scripts/sync_spec.py from vectors/amounts.json of lean-payroll-ca. Do not edit.

  @spec_version "5.1.2"
  @amounts %{
    workers_comp: [
      %{
        year: 2_024,
        yt: 10_201_700,
        sk: 9_994_500,
        qc: 9_400_000,
        pe: 7_840_000,
        on: 11_250_000,
        nu: 11_060_000,
        nt: 11_060_000,
        ns: 7_250_000,
        nl: 7_695_500,
        nb: 7_690_000,
        mb: 16_051_000,
        bc: 11_670_000,
        ab: 10_460_000
      },
      %{
        year: 2_025,
        yt: 10_497_500,
        sk: 10_453_100,
        qc: 9_800_000,
        pe: 8_290_000,
        on: 11_700_000,
        nu: 11_390_000,
        nt: 11_260_000,
        ns: 7_630_000,
        nl: 7_934_500,
        nb: 8_420_000,
        mb: 16_705_000,
        bc: 12_150_000,
        ab: 10_640_000
      },
      %{
        year: 2_026,
        yt: 10_759_900,
        sk: 10_822_300,
        qc: 10_300_000,
        pe: 8_930_000,
        on: 12_170_000,
        nu: 11_730_000,
        nt: 11_600_000,
        ns: 7_990_000,
        nl: 8_093_500,
        nb: 8_580_000,
        mb: 17_150_000,
        bc: 12_750_000,
        ab: 11_090_000
      },
      %{
        year: 2_027,
        yt: 11_158_000,
        sk: 11_247_700,
        qc: 10_600_000,
        pe: 9_310_000,
        on: 12_670_000,
        nu: 12_080_000,
        nt: 11_690_000,
        ns: 8_330_000,
        nl: 8_280_000,
        nb: 8_820_000,
        mb: 17_802_000,
        bc: 13_080_000,
        ab: 11_450_000
      }
    ],
    territorial_rate: 200,
    spec_version: "5.1.2",
    payroll_taxes: [
      %{
        year: 2_024,
        on: %{
          tiers: [
            %{up_to: 20_000_000, rate: 980},
            %{up_to: 23_000_000, rate: 1_101},
            %{up_to: 26_000_000, rate: 1_223},
            %{up_to: 29_000_000, rate: 1_344},
            %{up_to: 32_000_000, rate: 1_465},
            %{up_to: 35_000_000, rate: 1_586},
            %{up_to: 38_000_000, rate: 1_708},
            %{up_to: 40_000_000, rate: 1_829}
          ],
          rate: 1_950,
          limit: 500_000_000,
          exemption: 100_000_000
        },
        nl: %{rate: 2_000, exemption: 200_000_000},
        mb: %{top: 450_000_000, rate: 2_150, notch_rate: 4_300, exemption: 225_000_000},
        bccharity: %{top: 450_000_000, rate: 1_950, notch_rate: 2_925, exemption: 150_000_000},
        bc: %{top: 150_000_000, rate: 1_950, notch_rate: 5_850, exemption: 100_000_000}
      },
      %{
        year: 2_025,
        on: %{
          tiers: [
            %{up_to: 20_000_000, rate: 980},
            %{up_to: 23_000_000, rate: 1_101},
            %{up_to: 26_000_000, rate: 1_223},
            %{up_to: 29_000_000, rate: 1_344},
            %{up_to: 32_000_000, rate: 1_465},
            %{up_to: 35_000_000, rate: 1_586},
            %{up_to: 38_000_000, rate: 1_708},
            %{up_to: 40_000_000, rate: 1_829}
          ],
          rate: 1_950,
          limit: 500_000_000,
          exemption: 100_000_000
        },
        nl: %{rate: 2_000, exemption: 200_000_000},
        mb: %{top: 450_000_000, rate: 2_150, notch_rate: 4_300, exemption: 225_000_000},
        bccharity: %{top: 450_000_000, rate: 1_950, notch_rate: 2_925, exemption: 150_000_000},
        bc: %{top: 150_000_000, rate: 1_950, notch_rate: 5_850, exemption: 100_000_000}
      },
      %{
        year: 2_026,
        on: %{
          tiers: [
            %{up_to: 20_000_000, rate: 980},
            %{up_to: 23_000_000, rate: 1_101},
            %{up_to: 26_000_000, rate: 1_223},
            %{up_to: 29_000_000, rate: 1_344},
            %{up_to: 32_000_000, rate: 1_465},
            %{up_to: 35_000_000, rate: 1_586},
            %{up_to: 38_000_000, rate: 1_708},
            %{up_to: 40_000_000, rate: 1_829}
          ],
          rate: 1_950,
          limit: 500_000_000,
          exemption: 100_000_000
        },
        nl: %{rate: 2_000, exemption: 200_000_000},
        mb: %{top: 500_000_000, rate: 2_150, notch_rate: 4_300, exemption: 250_000_000},
        bccharity: %{top: 450_000_000, rate: 1_950, notch_rate: 2_925, exemption: 150_000_000},
        bc: %{top: 150_000_000, rate: 1_950, notch_rate: 5_850, exemption: 100_000_000}
      },
      %{
        year: 2_027,
        on: %{
          tiers: [
            %{up_to: 20_000_000, rate: 980},
            %{up_to: 23_000_000, rate: 1_101},
            %{up_to: 26_000_000, rate: 1_223},
            %{up_to: 29_000_000, rate: 1_344},
            %{up_to: 32_000_000, rate: 1_465},
            %{up_to: 35_000_000, rate: 1_586},
            %{up_to: 38_000_000, rate: 1_708},
            %{up_to: 40_000_000, rate: 1_829}
          ],
          rate: 1_950,
          limit: 500_000_000,
          exemption: 100_000_000
        },
        nl: %{rate: 2_000, exemption: 200_000_000},
        mb: %{top: 500_000_000, rate: 2_150, notch_rate: 4_300, exemption: 250_000_000},
        bccharity: %{top: 450_000_000, rate: 1_950, notch_rate: 2_925, exemption: 150_000_000},
        bc: %{top: 150_000_000, rate: 1_950, notch_rate: 5_850, exemption: 100_000_000}
      }
    ],
    editions: [
      %{
        quebec: %{
          workers_max: 138_000,
          workers_by_period: false,
          qpp_rate: 640,
          qpp_max_total: 416_000,
          qpp_max_base: 351_000,
          qpp_base_rate: 540,
          qpip_rate_per100000: 494,
          qpip_max_premium: 46_436,
          qpip_max_insurable: 9_400_000,
          qpip_employer_rate_per100000: 692,
          qpip_employer_max: 65_048,
          hsf: %{upper: 750_000_000, slope: 4_015, public_rate: 426, primary_slope: 4_631, primary_base: 7_869, base: 12_485},
          ei_rate: 132,
          ei_max_premium: 83_424,
          brackets: [
            %{threshold: 0, rate: 1_400, k: 0},
            %{threshold: 5_178_000, rate: 1_900, k: 258_900},
            %{threshold: 10_354_500, rate: 2_400, k: 776_600},
            %{threshold: 12_600_000, rate: 2_575, k: 997_100}
          ],
          basic_amount: 1_805_600,
          abatement_per1000: 165
        },
        provinces: %{
          yt: %{
            rule: %{kind: :yukon},
            claim: %{kind: :federal},
            brackets: [
              %{threshold: 0, rate: 640, k: 0},
              %{threshold: 5_586_700, rate: 900, k: 145_300},
              %{threshold: 11_173_300, rate: 1_090, k: 357_500},
              %{threshold: 17_320_500, rate: 1_280, k: 686_600},
              %{threshold: 50_000_000, rate: 1_500, k: 1_786_600}
            ],
            basic_amount: 1_570_500
          },
          sk: %{
            rule: %{kind: :plain},
            claim: %{kind: :fixed},
            brackets: [
              %{threshold: 0, rate: 1_050, k: 0},
              %{threshold: 5_205_700, rate: 1_250, k: 104_100},
              %{threshold: 14_873_400, rate: 1_450, k: 401_600}
            ],
            basic_amount: 1_849_100
          },
          pe: %{
            rule: %{kind: :plain},
            claim: %{kind: :fixed},
            brackets: [
              %{threshold: 0, rate: 965, k: 0},
              %{threshold: 3_265_600, rate: 1_363, k: 130_000},
              %{threshold: 6_431_300, rate: 1_665, k: 324_200},
              %{threshold: 10_500_000, rate: 1_800, k: 465_900},
              %{threshold: 14_000_000, rate: 1_875, k: 570_900}
            ],
            basic_amount: 1_350_000
          },
          on: %{
            rule: %{surtax2: 710_800, surtax1: 555_400, reduction_base: 28_600, kind: :ontario, dependant: 52_900},
            claim: %{kind: :fixed},
            brackets: [
              %{threshold: 0, rate: 505, k: 0},
              %{threshold: 5_144_600, rate: 915, k: 210_900},
              %{threshold: 10_289_400, rate: 1_116, k: 417_700},
              %{threshold: 15_000_000, rate: 1_216, k: 567_700},
              %{threshold: 22_000_000, rate: 1_316, k: 787_700}
            ],
            basic_amount: 1_239_900
          },
          nu: %{
            rule: %{kind: :plain},
            claim: %{kind: :fixed},
            brackets: [
              %{threshold: 0, rate: 400, k: 0},
              %{threshold: 5_326_800, rate: 700, k: 159_800},
              %{threshold: 10_653_700, rate: 900, k: 372_900},
              %{threshold: 17_320_500, rate: 1_150, k: 805_900}
            ],
            basic_amount: 1_876_700
          },
          nt: %{
            rule: %{kind: :plain},
            claim: %{kind: :fixed},
            brackets: [
              %{threshold: 0, rate: 590, k: 0},
              %{threshold: 5_059_700, rate: 860, k: 136_600},
              %{threshold: 10_119_800, rate: 1_220, k: 500_900},
              %{threshold: 16_452_500, rate: 1_405, k: 805_300}
            ],
            basic_amount: 1_737_300
          },
          ns: %{
            rule: %{kind: :plain},
            claim: %{stop: 7_500_000, start: 2_500_000, kind: :slide, floor: 848_100},
            brackets: [
              %{threshold: 0, rate: 879, k: 0},
              %{threshold: 2_959_000, rate: 1_495, k: 182_300},
              %{threshold: 5_918_000, rate: 1_667, k: 284_100},
              %{threshold: 9_300_000, rate: 1_750, k: 361_300},
              %{threshold: 15_000_000, rate: 2_100, k: 886_300}
            ],
            basic_amount: 1_148_100
          },
          nl: %{
            rule: %{kind: :plain},
            claim: %{kind: :fixed},
            brackets: [
              %{threshold: 0, rate: 870, k: 0},
              %{threshold: 4_319_800, rate: 1_450, k: 250_500},
              %{threshold: 8_639_500, rate: 1_580, k: 362_900},
              %{threshold: 15_424_400, rate: 1_780, k: 671_300},
              %{threshold: 21_594_300, rate: 1_980, k: 1_103_200},
              %{threshold: 27_587_000, rate: 2_080, k: 1_379_100},
              %{threshold: 55_173_900, rate: 2_130, k: 1_655_000},
              %{threshold: 110_347_800, rate: 2_180, k: 2_206_700}
            ],
            basic_amount: 1_081_800
          },
          nb: %{
            rule: %{kind: :plain},
            claim: %{kind: :fixed},
            brackets: [
              %{threshold: 0, rate: 940, k: 0},
              %{threshold: 4_995_800, rate: 1_400, k: 229_800},
              %{threshold: 9_991_600, rate: 1_600, k: 429_600},
              %{threshold: 18_506_400, rate: 1_950, k: 1_077_400}
            ],
            basic_amount: 1_304_400
          },
          mb: %{
            rule: %{kind: :plain},
            claim: %{kind: :fixed},
            brackets: [
              %{threshold: 0, rate: 1_080, k: 0},
              %{threshold: 4_700_000, rate: 1_275, k: 91_700},
              %{threshold: 10_000_000, rate: 1_740, k: 556_700}
            ],
            basic_amount: 1_578_000
          },
          bc: %{
            rule: %{reduction_start: 2_433_800, reduction_rate: 356, reduction_end: 3_970_300, reduction_base: 54_700, kind: :bc},
            claim: %{kind: :fixed},
            brackets: [
              %{threshold: 0, rate: 506, k: 0},
              %{threshold: 4_793_700, rate: 770, k: 126_600},
              %{threshold: 9_587_500, rate: 1_050, k: 395_000},
              %{threshold: 11_007_600, rate: 1_229, k: 592_000},
              %{threshold: 13_366_400, rate: 1_470, k: 914_200},
              %{threshold: 18_123_200, rate: 1_680, k: 1_294_800},
              %{threshold: 25_275_200, rate: 2_050, k: 2_229_900}
            ],
            basic_amount: 1_258_000
          },
          ab: %{
            rule: %{kind: :plain},
            claim: %{kind: :fixed},
            brackets: [
              %{threshold: 0, rate: 1_000, k: 0},
              %{threshold: 14_826_900, rate: 1_200, k: 296_500},
              %{threshold: 17_792_200, rate: 1_300, k: 474_500},
              %{threshold: 23_723_000, rate: 1_400, k: 711_700},
              %{threshold: 35_584_500, rate: 1_500, k: 1_067_500}
            ],
            basic_amount: 2_188_500
          }
        },
        pdoc: %{
          commission_cpp_floor: false,
          ceiling_credit: false,
          bonus_in_cpp_ceiling: false,
          bonus_ei_per_period: true,
          bonus_cpp_floor: "whole",
          pe: nil
        },
        fed: %{
          cea: 143_300,
          brackets: [
            %{threshold: 0, rate: 1_500, k: 0},
            %{threshold: 5_586_700, rate: 2_050, k: 307_300},
            %{threshold: 11_173_300, rate: 2_600, k: 921_800},
            %{threshold: 17_320_500, rate: 2_900, k: 1_441_400},
            %{threshold: 24_675_200, rate: 3_300, k: 2_428_400}
          ],
          bpa_start: 17_320_500,
          bpa_min: 1_415_600,
          bpa_max: 1_570_500,
          bpa_end: 24_675_200
        },
        ei: %{rate: 166, max_premium: 104_912, max_insurable: 6_320_000},
        effective: "2024-01-01",
        edition: "2024-01",
        credit_floor: false,
        cpp: %{
          ympe: 6_850_000,
          yampe: 7_320_000,
          rate2: 400,
          rate: 595,
          max_total: 386_750,
          max_base: 321_750,
          max2: 18_800,
          exemption: 350_000,
          base_rate: 495
        }
      },
      %{
        quebec: %{
          workers_max: 142_000,
          workers_by_period: true,
          qpp_rate: 640,
          qpp_max_total: 433_920,
          qpp_max_base: 366_120,
          qpp_base_rate: 540,
          qpip_rate_per100000: 494,
          qpip_max_premium: 48_412,
          qpip_max_insurable: 9_800_000,
          qpip_employer_rate_per100000: 692,
          qpip_employer_max: 67_816,
          hsf: %{upper: 780_000_000, slope: 3_838, public_rate: 426, primary_slope: 4_426, primary_base: 8_074, base: 12_662},
          ei_rate: 131,
          ei_max_premium: 86_067,
          brackets: [
            %{threshold: 0, rate: 1_400, k: 0},
            %{threshold: 5_325_500, rate: 1_900, k: 266_200},
            %{threshold: 10_649_500, rate: 2_400, k: 798_700},
            %{threshold: 12_959_000, rate: 2_575, k: 1_025_500}
          ],
          basic_amount: 1_857_100,
          abatement_per1000: 165
        },
        provinces: %{
          yt: %{
            rule: %{kind: :yukon},
            claim: %{kind: :federal},
            brackets: [
              %{threshold: 0, rate: 640, k: 0},
              %{threshold: 5_737_500, rate: 900, k: 149_200},
              %{threshold: 11_475_000, rate: 1_090, k: 367_200},
              %{threshold: 17_788_200, rate: 1_280, k: 705_200},
              %{threshold: 50_000_000, rate: 1_500, k: 1_805_200}
            ],
            basic_amount: 1_612_900
          },
          sk: %{
            rule: %{kind: :plain},
            claim: %{kind: :fixed},
            brackets: [
              %{threshold: 0, rate: 1_050, k: 0},
              %{threshold: 5_346_300, rate: 1_250, k: 106_900},
              %{threshold: 15_275_000, rate: 1_450, k: 412_400}
            ],
            basic_amount: 1_899_100
          },
          pe: %{
            rule: %{kind: :plain},
            claim: %{kind: :fixed},
            brackets: [
              %{threshold: 0, rate: 950, k: 0},
              %{threshold: 3_332_800, rate: 1_347, k: 132_300},
              %{threshold: 6_465_600, rate: 1_660, k: 334_700},
              %{threshold: 10_500_000, rate: 1_762, k: 441_800},
              %{threshold: 14_000_000, rate: 1_900, k: 635_000}
            ],
            basic_amount: 1_425_000
          },
          on: %{
            rule: %{surtax2: 730_700, surtax1: 571_000, reduction_base: 29_400, kind: :ontario, dependant: 54_400},
            claim: %{kind: :fixed},
            brackets: [
              %{threshold: 0, rate: 505, k: 0},
              %{threshold: 5_288_600, rate: 915, k: 216_800},
              %{threshold: 10_577_500, rate: 1_116, k: 429_400},
              %{threshold: 15_000_000, rate: 1_216, k: 579_400},
              %{threshold: 22_000_000, rate: 1_316, k: 799_400}
            ],
            basic_amount: 1_274_700
          },
          nu: %{
            rule: %{kind: :plain},
            claim: %{kind: :fixed},
            brackets: [
              %{threshold: 0, rate: 400, k: 0},
              %{threshold: 5_470_700, rate: 700, k: 164_100},
              %{threshold: 10_941_300, rate: 900, k: 382_900},
              %{threshold: 17_788_100, rate: 1_150, k: 827_600}
            ],
            basic_amount: 1_927_400
          },
          nt: %{
            rule: %{kind: :plain},
            claim: %{kind: :fixed},
            brackets: [
              %{threshold: 0, rate: 590, k: 0},
              %{threshold: 5_196_400, rate: 860, k: 140_300},
              %{threshold: 10_393_000, rate: 1_220, k: 514_500},
              %{threshold: 16_896_700, rate: 1_405, k: 827_000}
            ],
            basic_amount: 1_784_200
          },
          ns: %{
            rule: %{kind: :plain},
            claim: %{stop: 7_500_000, start: 2_500_000, kind: :slide, floor: 874_400},
            brackets: [
              %{threshold: 0, rate: 879, k: 0},
              %{threshold: 3_050_700, rate: 1_495, k: 187_900},
              %{threshold: 6_101_500, rate: 1_667, k: 292_900},
              %{threshold: 9_588_300, rate: 1_750, k: 372_500},
              %{threshold: 15_465_000, rate: 2_100, k: 913_700}
            ],
            basic_amount: 1_174_400
          },
          nl: %{
            rule: %{kind: :plain},
            claim: %{kind: :fixed},
            brackets: [
              %{threshold: 0, rate: 870, k: 0},
              %{threshold: 4_419_200, rate: 1_450, k: 256_300},
              %{threshold: 8_838_200, rate: 1_580, k: 371_200},
              %{threshold: 15_779_200, rate: 1_780, k: 686_800},
              %{threshold: 22_091_000, rate: 1_980, k: 1_128_600},
              %{threshold: 28_221_400, rate: 2_080, k: 1_410_800},
              %{threshold: 56_442_900, rate: 2_130, k: 1_693_000},
              %{threshold: 112_885_800, rate: 2_180, k: 2_257_500}
            ],
            basic_amount: 1_106_700
          },
          nb: %{
            rule: %{kind: :plain},
            claim: %{kind: :fixed},
            brackets: [
              %{threshold: 0, rate: 940, k: 0},
              %{threshold: 5_130_600, rate: 1_400, k: 236_000},
              %{threshold: 10_261_400, rate: 1_600, k: 441_200},
              %{threshold: 19_006_000, rate: 1_950, k: 1_106_400}
            ],
            basic_amount: 1_339_600
          },
          mb: %{
            rule: %{kind: :plain},
            claim: %{stop: 40_000_000, start: 20_000_000, kind: :slide, floor: 0},
            brackets: [
              %{threshold: 0, rate: 1_080, k: 0},
              %{threshold: 4_756_400, rate: 1_275, k: 92_700},
              %{threshold: 10_120_000, rate: 1_740, k: 563_300}
            ],
            basic_amount: 1_596_900
          },
          bc: %{
            rule: %{reduction_start: 2_502_000, reduction_rate: 356, reduction_end: 4_080_700, reduction_base: 56_200, kind: :bc},
            claim: %{kind: :fixed},
            brackets: [
              %{threshold: 0, rate: 506, k: 0},
              %{threshold: 4_927_900, rate: 770, k: 130_100},
              %{threshold: 9_856_000, rate: 1_050, k: 406_100},
              %{threshold: 11_315_800, rate: 1_229, k: 608_600},
              %{threshold: 13_740_700, rate: 1_470, k: 939_800},
              %{threshold: 18_630_600, rate: 1_680, k: 1_331_000},
              %{threshold: 25_982_900, rate: 2_050, k: 2_292_400}
            ],
            basic_amount: 1_293_200
          },
          ab: %{
            rule: %{kind: :plain},
            claim: %{kind: :fixed},
            brackets: [
              %{threshold: 0, rate: 1_000, k: 0},
              %{threshold: 15_123_400, rate: 1_200, k: 302_500},
              %{threshold: 18_148_100, rate: 1_300, k: 483_900},
              %{threshold: 24_197_400, rate: 1_400, k: 725_900},
              %{threshold: 36_296_100, rate: 1_500, k: 1_088_900}
            ],
            basic_amount: 2_232_300
          }
        },
        pdoc: %{
          commission_cpp_floor: false,
          ceiling_credit: true,
          bonus_in_cpp_ceiling: false,
          bonus_ei_per_period: true,
          bonus_cpp_floor: "ignored",
          pe: nil
        },
        fed: %{
          cea: 147_100,
          brackets: [
            %{threshold: 0, rate: 1_500, k: 0},
            %{threshold: 5_737_500, rate: 2_050, k: 315_600},
            %{threshold: 11_475_000, rate: 2_600, k: 946_700},
            %{threshold: 17_788_200, rate: 2_900, k: 1_480_300},
            %{threshold: 25_341_400, rate: 3_300, k: 2_494_000}
          ],
          bpa_start: 17_788_200,
          bpa_min: 1_453_800,
          bpa_max: 1_612_900,
          bpa_end: 25_341_400
        },
        ei: %{rate: 164, max_premium: 107_748, max_insurable: 6_570_000},
        effective: "2025-01-01",
        edition: "2025-01",
        credit_floor: true,
        cpp: %{
          ympe: 7_130_000,
          yampe: 8_120_000,
          rate2: 400,
          rate: 595,
          max_total: 403_410,
          max_base: 335_610,
          max2: 39_600,
          exemption: 350_000,
          base_rate: 495
        }
      },
      %{
        quebec: %{
          workers_max: 142_000,
          workers_by_period: true,
          qpp_rate: 640,
          qpp_max_total: 433_920,
          qpp_max_base: 366_120,
          qpp_base_rate: 540,
          qpip_rate_per100000: 494,
          qpip_max_premium: 48_412,
          qpip_max_insurable: 9_800_000,
          qpip_employer_rate_per100000: 692,
          qpip_employer_max: 67_816,
          hsf: %{upper: 780_000_000, slope: 3_838, public_rate: 426, primary_slope: 4_426, primary_base: 8_074, base: 12_662},
          ei_rate: 131,
          ei_max_premium: 86_067,
          brackets: [
            %{threshold: 0, rate: 1_400, k: 0},
            %{threshold: 5_325_500, rate: 1_900, k: 266_200},
            %{threshold: 10_649_500, rate: 2_400, k: 798_700},
            %{threshold: 12_959_000, rate: 2_575, k: 1_025_500}
          ],
          basic_amount: 1_857_100,
          abatement_per1000: 165
        },
        provinces: %{
          yt: %{
            rule: %{kind: :yukon},
            claim: %{kind: :federal},
            brackets: [
              %{threshold: 0, rate: 640, k: 0},
              %{threshold: 5_737_500, rate: 900, k: 149_200},
              %{threshold: 11_475_000, rate: 1_090, k: 367_200},
              %{threshold: 17_788_200, rate: 1_280, k: 705_200},
              %{threshold: 50_000_000, rate: 1_500, k: 1_805_200}
            ],
            basic_amount: 1_612_900
          },
          sk: %{
            rule: %{kind: :plain},
            claim: %{kind: :fixed},
            brackets: [
              %{threshold: 0, rate: 1_050, k: 0},
              %{threshold: 5_346_300, rate: 1_250, k: 106_900},
              %{threshold: 15_275_000, rate: 1_450, k: 412_400}
            ],
            basic_amount: 1_999_100
          },
          pe: %{
            rule: %{kind: :plain},
            claim: %{kind: :fixed},
            brackets: [
              %{threshold: 0, rate: 950, k: 0},
              %{threshold: 3_332_800, rate: 1_347, k: 132_300},
              %{threshold: 6_465_600, rate: 1_660, k: 334_700},
              %{threshold: 10_500_000, rate: 1_762, k: 441_800},
              %{threshold: 14_000_000, rate: 1_900, k: 635_000}
            ],
            basic_amount: 1_505_000
          },
          on: %{
            rule: %{surtax2: 730_700, surtax1: 571_000, reduction_base: 29_400, kind: :ontario, dependant: 54_400},
            claim: %{kind: :fixed},
            brackets: [
              %{threshold: 0, rate: 505, k: 0},
              %{threshold: 5_288_600, rate: 915, k: 216_800},
              %{threshold: 10_577_500, rate: 1_116, k: 429_400},
              %{threshold: 15_000_000, rate: 1_216, k: 579_400},
              %{threshold: 22_000_000, rate: 1_316, k: 799_400}
            ],
            basic_amount: 1_274_700
          },
          nu: %{
            rule: %{kind: :plain},
            claim: %{kind: :fixed},
            brackets: [
              %{threshold: 0, rate: 400, k: 0},
              %{threshold: 5_470_700, rate: 700, k: 164_100},
              %{threshold: 10_941_300, rate: 900, k: 382_900},
              %{threshold: 17_788_100, rate: 1_150, k: 827_600}
            ],
            basic_amount: 1_927_400
          },
          nt: %{
            rule: %{kind: :plain},
            claim: %{kind: :fixed},
            brackets: [
              %{threshold: 0, rate: 590, k: 0},
              %{threshold: 5_196_400, rate: 860, k: 140_300},
              %{threshold: 10_393_000, rate: 1_220, k: 514_500},
              %{threshold: 16_896_700, rate: 1_405, k: 827_000}
            ],
            basic_amount: 1_784_200
          },
          ns: %{
            rule: %{kind: :plain},
            claim: %{kind: :fixed},
            brackets: [
              %{threshold: 0, rate: 879, k: 0},
              %{threshold: 3_050_700, rate: 1_495, k: 187_900},
              %{threshold: 6_101_500, rate: 1_667, k: 292_900},
              %{threshold: 9_588_300, rate: 1_750, k: 372_500},
              %{threshold: 15_465_000, rate: 2_100, k: 913_700}
            ],
            basic_amount: 1_174_400
          },
          nl: %{
            rule: %{kind: :plain},
            claim: %{kind: :fixed},
            brackets: [
              %{threshold: 0, rate: 870, k: 0},
              %{threshold: 4_419_200, rate: 1_450, k: 256_300},
              %{threshold: 8_838_200, rate: 1_580, k: 371_200},
              %{threshold: 15_779_200, rate: 1_780, k: 686_800},
              %{threshold: 22_091_000, rate: 1_980, k: 1_128_600},
              %{threshold: 28_221_400, rate: 2_080, k: 1_410_800},
              %{threshold: 56_442_900, rate: 2_130, k: 1_693_000},
              %{threshold: 112_885_800, rate: 2_180, k: 2_257_500}
            ],
            basic_amount: 1_106_700
          },
          nb: %{
            rule: %{kind: :plain},
            claim: %{kind: :fixed},
            brackets: [
              %{threshold: 0, rate: 940, k: 0},
              %{threshold: 5_130_600, rate: 1_400, k: 236_000},
              %{threshold: 10_261_400, rate: 1_600, k: 441_200},
              %{threshold: 19_006_000, rate: 1_950, k: 1_106_400}
            ],
            basic_amount: 1_339_600
          },
          mb: %{
            rule: %{kind: :plain},
            claim: %{stop: 40_000_000, start: 20_000_000, kind: :slide, floor: 0},
            brackets: [
              %{threshold: 0, rate: 1_080, k: 0},
              %{threshold: 4_651_300, rate: 1_275, k: 90_700},
              %{threshold: 9_879_600, rate: 1_740, k: 550_100}
            ],
            basic_amount: 1_559_100
          },
          bc: %{
            rule: %{reduction_start: 2_502_000, reduction_rate: 356, reduction_end: 4_080_700, reduction_base: 56_200, kind: :bc},
            claim: %{kind: :fixed},
            brackets: [
              %{threshold: 0, rate: 506, k: 0},
              %{threshold: 4_927_900, rate: 770, k: 130_100},
              %{threshold: 9_856_000, rate: 1_050, k: 406_100},
              %{threshold: 11_315_800, rate: 1_229, k: 608_600},
              %{threshold: 13_740_700, rate: 1_470, k: 939_800},
              %{threshold: 18_630_600, rate: 1_680, k: 1_331_000},
              %{threshold: 25_982_900, rate: 2_050, k: 2_292_400}
            ],
            basic_amount: 1_293_200
          },
          ab: %{
            rule: %{kind: :alberta, credit_rate_num: 4, credit_rate_den: 6, credit_floor: 360_000},
            claim: %{kind: :fixed},
            brackets: [
              %{threshold: 0, rate: 600, k: 0},
              %{threshold: 6_000_000, rate: 1_000, k: 240_000},
              %{threshold: 15_123_400, rate: 1_200, k: 542_500},
              %{threshold: 18_148_100, rate: 1_300, k: 723_900},
              %{threshold: 24_197_400, rate: 1_400, k: 965_900},
              %{threshold: 36_296_100, rate: 1_500, k: 1_328_900}
            ],
            basic_amount: 2_232_300
          }
        },
        pdoc: %{
          commission_cpp_floor: true,
          ceiling_credit: true,
          bonus_in_cpp_ceiling: true,
          bonus_ei_per_period: true,
          bonus_cpp_floor: "ignored",
          pe: nil
        },
        fed: %{
          cea: 147_100,
          brackets: [
            %{threshold: 0, rate: 1_400, k: 0},
            %{threshold: 5_737_500, rate: 2_050, k: 372_900},
            %{threshold: 11_475_000, rate: 2_600, k: 1_004_100},
            %{threshold: 17_788_200, rate: 2_900, k: 1_537_700},
            %{threshold: 25_341_400, rate: 3_300, k: 2_551_400}
          ],
          bpa_start: 17_788_200,
          bpa_min: 1_453_800,
          bpa_max: 1_612_900,
          bpa_end: 25_341_400
        },
        ei: %{rate: 164, max_premium: 107_748, max_insurable: 6_570_000},
        effective: "2025-07-01",
        edition: "2025-07",
        credit_floor: true,
        cpp: %{
          ympe: 7_130_000,
          yampe: 8_120_000,
          rate2: 400,
          rate: 595,
          max_total: 403_410,
          max_base: 335_610,
          max2: 39_600,
          exemption: 350_000,
          base_rate: 495
        }
      },
      %{
        quebec: %{
          workers_max: 145_000,
          workers_by_period: true,
          qpp_rate: 630,
          qpp_max_total: 447_930,
          qpp_max_base: 376_830,
          qpp_base_rate: 530,
          qpip_rate_per100000: 430,
          qpip_max_premium: 44_290,
          qpip_max_insurable: 10_300_000,
          qpip_employer_rate_per100000: 602,
          qpip_employer_max: 62_006,
          hsf: %{upper: 780_000_000, slope: 3_838, public_rate: 426, primary_slope: 4_426, primary_base: 8_074, base: 12_662},
          ei_rate: 130,
          ei_max_premium: 89_570,
          brackets: [
            %{threshold: 0, rate: 1_400, k: 0},
            %{threshold: 5_434_500, rate: 1_900, k: 271_700},
            %{threshold: 10_868_000, rate: 2_400, k: 815_100},
            %{threshold: 13_224_500, rate: 2_575, k: 1_046_500}
          ],
          basic_amount: 1_895_200,
          abatement_per1000: 165
        },
        provinces: %{
          yt: %{
            rule: %{kind: :yukon},
            claim: %{kind: :federal},
            brackets: [
              %{threshold: 0, rate: 640, k: 0},
              %{threshold: 5_852_300, rate: 900, k: 152_200},
              %{threshold: 11_704_500, rate: 1_090, k: 374_500},
              %{threshold: 18_144_000, rate: 1_280, k: 719_300},
              %{threshold: 50_000_000, rate: 1_500, k: 1_819_300}
            ],
            basic_amount: 1_645_200
          },
          sk: %{
            rule: %{kind: :plain},
            claim: %{kind: :fixed},
            brackets: [
              %{threshold: 0, rate: 1_050, k: 0},
              %{threshold: 5_453_200, rate: 1_250, k: 109_100},
              %{threshold: 15_580_500, rate: 1_450, k: 420_700}
            ],
            basic_amount: 2_038_100
          },
          pe: %{
            rule: %{kind: :plain},
            claim: %{kind: :fixed},
            brackets: [
              %{threshold: 0, rate: 950, k: 0},
              %{threshold: 3_392_800, rate: 1_347, k: 134_700},
              %{threshold: 6_582_000, rate: 1_660, k: 340_700},
              %{threshold: 10_689_000, rate: 1_762, k: 449_700},
              %{threshold: 14_252_000, rate: 1_900, k: 646_400}
            ],
            basic_amount: 1_500_000
          },
          on: %{
            rule: %{surtax2: 744_600, surtax1: 581_800, reduction_base: 30_000, kind: :ontario, dependant: 55_400},
            claim: %{kind: :fixed},
            brackets: [
              %{threshold: 0, rate: 505, k: 0},
              %{threshold: 5_389_100, rate: 915, k: 221_000},
              %{threshold: 10_778_500, rate: 1_116, k: 437_600},
              %{threshold: 15_000_000, rate: 1_216, k: 587_600},
              %{threshold: 22_000_000, rate: 1_316, k: 807_600}
            ],
            basic_amount: 1_298_900
          },
          nu: %{
            rule: %{kind: :plain},
            claim: %{kind: :fixed},
            brackets: [
              %{threshold: 0, rate: 400, k: 0},
              %{threshold: 5_580_100, rate: 700, k: 167_400},
              %{threshold: 11_160_200, rate: 900, k: 390_600},
              %{threshold: 18_143_900, rate: 1_150, k: 844_200}
            ],
            basic_amount: 1_965_900
          },
          nt: %{
            rule: %{kind: :plain},
            claim: %{kind: :fixed},
            brackets: [
              %{threshold: 0, rate: 590, k: 0},
              %{threshold: 5_300_300, rate: 860, k: 143_100},
              %{threshold: 10_600_900, rate: 1_220, k: 524_700},
              %{threshold: 17_234_600, rate: 1_405, k: 843_600}
            ],
            basic_amount: 1_819_800
          },
          ns: %{
            rule: %{kind: :plain},
            claim: %{kind: :fixed},
            brackets: [
              %{threshold: 0, rate: 879, k: 0},
              %{threshold: 3_099_500, rate: 1_495, k: 190_900},
              %{threshold: 6_199_100, rate: 1_667, k: 297_600},
              %{threshold: 9_741_700, rate: 1_750, k: 378_400},
              %{threshold: 15_712_400, rate: 2_100, k: 928_300}
            ],
            basic_amount: 1_193_200
          },
          nl: %{
            rule: %{kind: :plain},
            claim: %{kind: :fixed},
            brackets: [
              %{threshold: 0, rate: 870, k: 0},
              %{threshold: 4_467_800, rate: 1_450, k: 259_100},
              %{threshold: 8_935_400, rate: 1_580, k: 375_300},
              %{threshold: 15_952_800, rate: 1_780, k: 694_300},
              %{threshold: 22_334_000, rate: 1_980, k: 1_141_000},
              %{threshold: 28_531_900, rate: 2_080, k: 1_426_300},
              %{threshold: 57_063_800, rate: 2_130, k: 1_711_700},
              %{threshold: 114_127_500, rate: 2_180, k: 2_282_300}
            ],
            basic_amount: 1_118_800
          },
          nb: %{
            rule: %{kind: :plain},
            claim: %{kind: :fixed},
            brackets: [
              %{threshold: 0, rate: 940, k: 0},
              %{threshold: 5_233_300, rate: 1_400, k: 240_700},
              %{threshold: 10_466_600, rate: 1_600, k: 450_100},
              %{threshold: 19_386_100, rate: 1_950, k: 1_128_600}
            ],
            basic_amount: 1_366_400
          },
          mb: %{
            rule: %{kind: :plain},
            claim: %{stop: 40_000_000, start: 20_000_000, kind: :slide, floor: 0},
            brackets: [
              %{threshold: 0, rate: 1_080, k: 0},
              %{threshold: 4_700_000, rate: 1_275, k: 91_700},
              %{threshold: 10_000_000, rate: 1_740, k: 556_700}
            ],
            basic_amount: 1_578_000
          },
          bc: %{
            rule: %{reduction_start: 2_557_000, reduction_rate: 356, reduction_end: 4_172_200, reduction_base: 57_500, kind: :bc},
            claim: %{kind: :fixed},
            brackets: [
              %{threshold: 0, rate: 506, k: 0},
              %{threshold: 5_036_300, rate: 770, k: 133_000},
              %{threshold: 10_072_800, rate: 1_050, k: 415_000},
              %{threshold: 11_564_800, rate: 1_229, k: 622_000},
              %{threshold: 14_043_000, rate: 1_470, k: 960_400},
              %{threshold: 19_040_500, rate: 1_680, k: 1_360_300},
              %{threshold: 26_554_500, rate: 2_050, k: 2_342_800}
            ],
            basic_amount: 1_321_600
          },
          ab: %{
            rule: %{kind: :alberta, credit_rate_num: 2, credit_rate_den: 8, credit_floor: 489_600},
            claim: %{kind: :fixed},
            brackets: [
              %{threshold: 0, rate: 800, k: 0},
              %{threshold: 6_120_000, rate: 1_000, k: 122_400},
              %{threshold: 15_425_900, rate: 1_200, k: 430_900},
              %{threshold: 18_511_100, rate: 1_300, k: 616_000},
              %{threshold: 24_681_300, rate: 1_400, k: 862_800},
              %{threshold: 37_022_000, rate: 1_500, k: 1_233_100}
            ],
            basic_amount: 2_276_900
          }
        },
        pdoc: %{
          commission_cpp_floor: true,
          ceiling_credit: true,
          bonus_in_cpp_ceiling: true,
          bonus_ei_per_period: false,
          bonus_cpp_floor: "baseShare",
          pe: %{
            rule: %{kind: :plain},
            claim: %{kind: :fixed},
            brackets: [
              %{threshold: 0, rate: 950, k: 0},
              %{threshold: 3_392_800, rate: 1_347, k: 134_700},
              %{threshold: 6_582_000, rate: 1_660, k: 340_700},
              %{threshold: 10_689_000, rate: 1_762, k: 449_700},
              %{threshold: 14_225_000, rate: 1_900, k: 646_000}
            ],
            basic_amount: 1_500_000
          }
        },
        fed: %{
          cea: 150_100,
          brackets: [
            %{threshold: 0, rate: 1_400, k: 0},
            %{threshold: 5_852_300, rate: 2_050, k: 380_400},
            %{threshold: 11_704_500, rate: 2_600, k: 1_024_100},
            %{threshold: 18_144_000, rate: 2_900, k: 1_568_500},
            %{threshold: 25_848_200, rate: 3_300, k: 2_602_400}
          ],
          bpa_start: 18_144_000,
          bpa_min: 1_482_900,
          bpa_max: 1_645_200,
          bpa_end: 25_848_200
        },
        ei: %{rate: 163, max_premium: 112_307, max_insurable: 6_890_000},
        effective: "2026-01-01",
        edition: "2026-01",
        credit_floor: true,
        cpp: %{
          ympe: 7_460_000,
          yampe: 8_500_000,
          rate2: 400,
          rate: 595,
          max_total: 423_045,
          max_base: 351_945,
          max2: 41_600,
          exemption: 350_000,
          base_rate: 495
        }
      },
      %{
        quebec: %{
          workers_max: 145_000,
          workers_by_period: true,
          qpp_rate: 630,
          qpp_max_total: 447_930,
          qpp_max_base: 376_830,
          qpp_base_rate: 530,
          qpip_rate_per100000: 430,
          qpip_max_premium: 44_290,
          qpip_max_insurable: 10_300_000,
          qpip_employer_rate_per100000: 602,
          qpip_employer_max: 62_006,
          hsf: %{upper: 780_000_000, slope: 3_838, public_rate: 426, primary_slope: 4_426, primary_base: 8_074, base: 12_662},
          ei_rate: 130,
          ei_max_premium: 89_570,
          brackets: [
            %{threshold: 0, rate: 1_400, k: 0},
            %{threshold: 5_434_500, rate: 1_900, k: 271_700},
            %{threshold: 10_868_000, rate: 2_400, k: 815_100},
            %{threshold: 13_224_500, rate: 2_575, k: 1_046_500}
          ],
          basic_amount: 1_895_200,
          abatement_per1000: 165
        },
        provinces: %{
          yt: %{
            rule: %{kind: :yukon},
            claim: %{kind: :federal},
            brackets: [
              %{threshold: 0, rate: 640, k: 0},
              %{threshold: 5_852_300, rate: 900, k: 152_200},
              %{threshold: 11_704_500, rate: 1_090, k: 374_500},
              %{threshold: 18_144_000, rate: 1_280, k: 719_300},
              %{threshold: 50_000_000, rate: 1_500, k: 1_819_300}
            ],
            basic_amount: 1_645_200
          },
          sk: %{
            rule: %{kind: :plain},
            claim: %{kind: :fixed},
            brackets: [
              %{threshold: 0, rate: 1_050, k: 0},
              %{threshold: 5_453_200, rate: 1_250, k: 109_100},
              %{threshold: 15_580_500, rate: 1_450, k: 420_700}
            ],
            basic_amount: 2_038_100
          },
          pe: %{
            rule: %{kind: :plain},
            claim: %{kind: :fixed},
            brackets: [
              %{threshold: 0, rate: 950, k: 0},
              %{threshold: 3_392_800, rate: 1_347, k: 134_700},
              %{threshold: 6_582_000, rate: 1_660, k: 340_700},
              %{threshold: 10_689_000, rate: 1_762, k: 449_700},
              %{threshold: 14_252_000, rate: 1_900, k: 646_400},
              %{threshold: 20_000_000, rate: 2_100, k: 1_046_400}
            ],
            basic_amount: 1_500_000
          },
          on: %{
            rule: %{surtax2: 744_600, surtax1: 581_800, reduction_base: 30_000, kind: :ontario, dependant: 55_400},
            claim: %{kind: :fixed},
            brackets: [
              %{threshold: 0, rate: 505, k: 0},
              %{threshold: 5_389_100, rate: 915, k: 221_000},
              %{threshold: 10_778_500, rate: 1_116, k: 437_600},
              %{threshold: 15_000_000, rate: 1_216, k: 587_600},
              %{threshold: 22_000_000, rate: 1_316, k: 807_600}
            ],
            basic_amount: 1_298_900
          },
          nu: %{
            rule: %{kind: :plain},
            claim: %{kind: :fixed},
            brackets: [
              %{threshold: 0, rate: 400, k: 0},
              %{threshold: 5_580_100, rate: 700, k: 167_400},
              %{threshold: 11_160_200, rate: 900, k: 390_600},
              %{threshold: 18_143_900, rate: 1_150, k: 844_200}
            ],
            basic_amount: 1_965_900
          },
          nt: %{
            rule: %{kind: :plain},
            claim: %{kind: :fixed},
            brackets: [
              %{threshold: 0, rate: 590, k: 0},
              %{threshold: 5_300_300, rate: 860, k: 143_100},
              %{threshold: 10_600_900, rate: 1_220, k: 524_700},
              %{threshold: 17_234_600, rate: 1_405, k: 843_600}
            ],
            basic_amount: 1_819_800
          },
          ns: %{
            rule: %{kind: :plain},
            claim: %{kind: :fixed},
            brackets: [
              %{threshold: 0, rate: 879, k: 0},
              %{threshold: 3_099_500, rate: 1_495, k: 190_900},
              %{threshold: 6_199_100, rate: 1_667, k: 297_600},
              %{threshold: 9_741_700, rate: 1_750, k: 378_400},
              %{threshold: 15_712_400, rate: 2_100, k: 928_300}
            ],
            basic_amount: 1_193_200
          },
          nl: %{
            rule: %{kind: :plain},
            claim: %{kind: :fixed},
            brackets: [
              %{threshold: 0, rate: 870, k: 0},
              %{threshold: 4_467_800, rate: 1_450, k: 259_100},
              %{threshold: 8_935_400, rate: 1_580, k: 375_300},
              %{threshold: 15_952_800, rate: 1_780, k: 694_300},
              %{threshold: 22_334_000, rate: 1_980, k: 1_141_000},
              %{threshold: 28_531_900, rate: 2_080, k: 1_426_300},
              %{threshold: 57_063_800, rate: 2_130, k: 1_711_700},
              %{threshold: 114_127_500, rate: 2_180, k: 2_282_300}
            ],
            basic_amount: 1_500_000
          },
          nb: %{
            rule: %{kind: :plain},
            claim: %{kind: :fixed},
            brackets: [
              %{threshold: 0, rate: 940, k: 0},
              %{threshold: 5_233_300, rate: 1_400, k: 240_700},
              %{threshold: 10_466_600, rate: 1_600, k: 450_100},
              %{threshold: 19_386_100, rate: 1_950, k: 1_128_600}
            ],
            basic_amount: 1_366_400
          },
          mb: %{
            rule: %{kind: :plain},
            claim: %{stop: 40_000_000, start: 20_000_000, kind: :slide, floor: 0},
            brackets: [
              %{threshold: 0, rate: 1_080, k: 0},
              %{threshold: 4_700_000, rate: 1_275, k: 91_700},
              %{threshold: 10_000_000, rate: 1_740, k: 556_700}
            ],
            basic_amount: 1_578_000
          },
          bc: %{
            rule: %{reduction_start: 2_557_000, reduction_rate: 356, reduction_end: 4_495_200, reduction_base: 80_500, kind: :bc},
            claim: %{kind: :fixed},
            brackets: [
              %{threshold: 0, rate: 614, k: 0},
              %{threshold: 5_036_300, rate: 770, k: 78_600},
              %{threshold: 10_072_800, rate: 1_050, k: 360_600},
              %{threshold: 11_564_800, rate: 1_229, k: 567_600},
              %{threshold: 14_043_000, rate: 1_470, k: 906_100},
              %{threshold: 19_040_500, rate: 1_680, k: 1_305_900},
              %{threshold: 26_554_500, rate: 2_050, k: 2_288_400}
            ],
            basic_amount: 1_321_600
          },
          ab: %{
            rule: %{kind: :alberta, credit_rate_num: 2, credit_rate_den: 8, credit_floor: 489_600},
            claim: %{kind: :fixed},
            brackets: [
              %{threshold: 0, rate: 800, k: 0},
              %{threshold: 6_120_000, rate: 1_000, k: 122_400},
              %{threshold: 15_425_900, rate: 1_200, k: 430_900},
              %{threshold: 18_511_100, rate: 1_300, k: 616_000},
              %{threshold: 24_681_300, rate: 1_400, k: 862_800},
              %{threshold: 37_022_000, rate: 1_500, k: 1_233_100}
            ],
            basic_amount: 2_276_900
          }
        },
        pdoc: %{
          commission_cpp_floor: true,
          ceiling_credit: true,
          bonus_in_cpp_ceiling: true,
          bonus_ei_per_period: false,
          bonus_cpp_floor: "baseShare",
          pe: nil
        },
        fed: %{
          cea: 150_100,
          brackets: [
            %{threshold: 0, rate: 1_400, k: 0},
            %{threshold: 5_852_300, rate: 2_050, k: 380_400},
            %{threshold: 11_704_500, rate: 2_600, k: 1_024_100},
            %{threshold: 18_144_000, rate: 2_900, k: 1_568_500},
            %{threshold: 25_848_200, rate: 3_300, k: 2_602_400}
          ],
          bpa_start: 18_144_000,
          bpa_min: 1_482_900,
          bpa_max: 1_645_200,
          bpa_end: 25_848_200
        },
        ei: %{rate: 163, max_premium: 112_307, max_insurable: 6_890_000},
        effective: "2026-07-01",
        edition: "2026-07",
        credit_floor: true,
        cpp: %{
          ympe: 7_460_000,
          yampe: 8_500_000,
          rate2: 400,
          rate: 595,
          max_total: 423_045,
          max_base: 351_945,
          max2: 41_600,
          exemption: 350_000,
          base_rate: 495
        }
      },
      %{
        quebec: %{
          workers_max: 149_500,
          workers_by_period: true,
          qpp_rate: 630,
          qpp_max_total: 461_160,
          qpp_max_base: 387_960,
          qpp_base_rate: 530,
          qpip_rate_per100000: 430,
          qpip_max_premium: 45_580,
          qpip_max_insurable: 10_600_000,
          qpip_employer_rate_per100000: 602,
          qpip_employer_max: 63_812,
          hsf: %{upper: 780_000_000, slope: 3_838, public_rate: 426, primary_slope: 4_426, primary_base: 8_074, base: 12_662},
          ei_rate: 129,
          ei_max_premium: 91_332,
          brackets: [
            %{threshold: 0, rate: 1_400, k: 0},
            %{threshold: 5_605_500, rate: 1_900, k: 280_200},
            %{threshold: 11_210_500, rate: 2_400, k: 840_800},
            %{threshold: 13_641_000, rate: 2_575, k: 1_079_500}
          ],
          basic_amount: 1_954_900,
          abatement_per1000: 165
        },
        provinces: %{
          yt: %{
            rule: %{kind: :yukon},
            claim: %{kind: :federal},
            brackets: [
              %{threshold: 0, rate: 640, k: 0},
              %{threshold: 6_004_400, rate: 900, k: 156_100},
              %{threshold: 12_008_800, rate: 1_090, k: 384_300},
              %{threshold: 18_615_700, rate: 1_280, k: 738_000},
              %{threshold: 50_000_000, rate: 1_500, k: 1_838_000}
            ],
            basic_amount: 1_687_900
          },
          sk: %{
            rule: %{kind: :plain},
            claim: %{kind: :fixed},
            brackets: [
              %{threshold: 0, rate: 1_050, k: 0},
              %{threshold: 5_595_000, rate: 1_250, k: 111_900},
              %{threshold: 15_985_600, rate: 1_450, k: 431_600}
            ],
            basic_amount: 2_141_100
          },
          pe: %{
            rule: %{kind: :plain},
            claim: %{kind: :fixed},
            brackets: [
              %{threshold: 0, rate: 950, k: 0},
              %{threshold: 3_392_800, rate: 1_347, k: 134_700},
              %{threshold: 6_582_000, rate: 1_660, k: 340_700},
              %{threshold: 10_689_000, rate: 1_762, k: 449_700},
              %{threshold: 14_252_000, rate: 1_900, k: 646_400},
              %{threshold: 20_000_000, rate: 2_000, k: 846_400}
            ],
            basic_amount: 1_500_000
          },
          on: %{
            rule: %{surtax2: 760_300, surtax1: 594_000, reduction_base: 30_600, kind: :ontario, dependant: 56_600},
            claim: %{kind: :fixed},
            brackets: [
              %{threshold: 0, rate: 505, k: 0},
              %{threshold: 5_502_300, rate: 915, k: 225_600},
              %{threshold: 11_004_900, rate: 1_116, k: 446_800},
              %{threshold: 15_000_000, rate: 1_216, k: 596_800},
              %{threshold: 22_000_000, rate: 1_316, k: 816_800}
            ],
            basic_amount: 1_326_100
          },
          nu: %{
            rule: %{kind: :plain},
            claim: %{kind: :fixed},
            brackets: [
              %{threshold: 0, rate: 400, k: 0},
              %{threshold: 5_725_200, rate: 700, k: 171_800},
              %{threshold: 11_450_300, rate: 900, k: 400_800},
              %{threshold: 18_615_600, rate: 1_150, k: 866_200}
            ],
            basic_amount: 2_017_000
          },
          nt: %{
            rule: %{kind: :plain},
            claim: %{kind: :fixed},
            brackets: [
              %{threshold: 0, rate: 590, k: 0},
              %{threshold: 5_438_100, rate: 860, k: 146_800},
              %{threshold: 10_876_500, rate: 1_220, k: 538_400},
              %{threshold: 17_682_700, rate: 1_405, k: 865_500}
            ],
            basic_amount: 1_867_200
          },
          ns: %{
            rule: %{kind: :plain},
            claim: %{kind: :fixed},
            brackets: [
              %{threshold: 0, rate: 879, k: 0},
              %{threshold: 3_208_000, rate: 1_495, k: 197_600},
              %{threshold: 6_416_000, rate: 1_667, k: 308_000},
              %{threshold: 10_082_700, rate: 1_750, k: 391_700},
              %{threshold: 16_262_400, rate: 2_100, k: 960_800}
            ],
            basic_amount: 1_235_000
          },
          nl: %{
            rule: %{kind: :plain},
            claim: %{kind: :fixed},
            brackets: [
              %{threshold: 0, rate: 870, k: 0},
              %{threshold: 4_615_200, rate: 1_450, k: 267_700},
              %{threshold: 9_230_300, rate: 1_580, k: 387_700},
              %{threshold: 16_479_200, rate: 1_780, k: 717_300},
              %{threshold: 23_071_000, rate: 1_980, k: 1_178_700},
              %{threshold: 29_473_400, rate: 2_080, k: 1_473_400},
              %{threshold: 58_946_900, rate: 2_130, k: 1_768_100},
              %{threshold: 117_893_800, rate: 2_180, k: 2_357_600}
            ],
            basic_amount: 1_549_500
          },
          nb: %{
            rule: %{kind: :plain},
            claim: %{kind: :fixed},
            brackets: [
              %{threshold: 0, rate: 940, k: 0},
              %{threshold: 5_369_300, rate: 1_400, k: 247_000},
              %{threshold: 10_738_800, rate: 1_600, k: 461_800},
              %{threshold: 19_890_200, rate: 1_950, k: 1_157_900}
            ],
            basic_amount: 1_401_900
          },
          mb: %{
            rule: %{kind: :plain},
            claim: %{stop: 40_000_000, start: 20_000_000, kind: :slide, floor: 0},
            brackets: [
              %{threshold: 0, rate: 1_080, k: 0},
              %{threshold: 4_700_000, rate: 1_275, k: 91_700},
              %{threshold: 10_000_000, rate: 1_740, k: 556_700}
            ],
            basic_amount: 1_578_000
          },
          bc: %{
            rule: %{reduction_start: 2_557_000, reduction_rate: 356, reduction_end: 4_495_200, reduction_base: 69_000, kind: :bc},
            claim: %{kind: :fixed},
            brackets: [
              %{threshold: 0, rate: 560, k: 0},
              %{threshold: 5_036_300, rate: 770, k: 105_800},
              %{threshold: 10_072_800, rate: 1_050, k: 387_800},
              %{threshold: 11_564_800, rate: 1_229, k: 594_800},
              %{threshold: 14_043_000, rate: 1_470, k: 933_200},
              %{threshold: 19_040_500, rate: 1_680, k: 1_333_100},
              %{threshold: 26_554_500, rate: 2_050, k: 2_315_600}
            ],
            basic_amount: 1_321_600
          },
          ab: %{
            rule: %{kind: :alberta, credit_rate_num: 2, credit_rate_den: 8, credit_floor: 499_392},
            claim: %{kind: :fixed},
            brackets: [
              %{threshold: 0, rate: 800, k: 0},
              %{threshold: 6_242_400, rate: 1_000, k: 124_800},
              %{threshold: 15_734_400, rate: 1_200, k: 439_500},
              %{threshold: 18_881_300, rate: 1_300, k: 628_300},
              %{threshold: 25_175_000, rate: 1_400, k: 880_100},
              %{threshold: 37_762_500, rate: 1_500, k: 1_257_700}
            ],
            basic_amount: 2_322_500
          }
        },
        pdoc: %{
          commission_cpp_floor: true,
          ceiling_credit: true,
          bonus_in_cpp_ceiling: true,
          bonus_ei_per_period: false,
          bonus_cpp_floor: "baseShare",
          pe: nil
        },
        fed: %{
          cea: 154_000,
          brackets: [
            %{threshold: 0, rate: 1_400, k: 0},
            %{threshold: 6_004_400, rate: 2_050, k: 390_300},
            %{threshold: 12_008_800, rate: 2_600, k: 1_050_800},
            %{threshold: 18_615_700, rate: 2_900, k: 1_609_200},
            %{threshold: 26_520_300, rate: 3_300, k: 2_670_100}
          ],
          bpa_start: 18_615_700,
          bpa_min: 1_521_400,
          bpa_max: 1_687_900,
          bpa_end: 26_520_300
        },
        ei: %{rate: 164, max_premium: 116_112, max_insurable: 7_080_000},
        effective: "2027-01-01",
        edition: "2027-01",
        credit_floor: true,
        cpp: %{
          ympe: 7_670_000,
          yampe: 8_740_000,
          rate2: 400,
          rate: 575,
          max_total: 420_900,
          max_base: 347_700,
          max2: 42_800,
          exemption: 350_000,
          base_rate: 475
        }
      }
    ],
    benefit_limits: [
      %{year: 2_024, money_purchase: 3_249_000, limit: 361_000},
      %{year: 2_025, money_purchase: 3_381_000, limit: 375_667},
      %{year: 2_026, money_purchase: 3_539_000, limit: 393_222},
      %{year: 2_027, money_purchase: 3_639_000, limit: 404_333}
    ]
  }

  def spec_version, do: @spec_version
  def all, do: @amounts
  def editions, do: @amounts.editions
end
