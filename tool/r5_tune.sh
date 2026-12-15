#!/bin/bash
# usage: tool/r5_tune.sh <name> <calib.json> <stage> <profile> [seed]   (tuning run in a private copy of assets/config)
name=$1; cal=$2; st=$3; prof=$4; seed=${5:-1}
d=$TEMP/r5tune_$name; rm -rf $d; mkdir -p $d; cp assets/config/*.json $d/
R5_OUT=$d R5_CALIB=$cal python tool/gen_r5_content.py >/dev/null
R5_CFG=$d R5_STAGES=$st R5_PROFILES=$prof R5_SEEDS=$seed R5_LOG=${R5_LOG:-0} flutter test test/sim/r5_calibrate_test.dart 2>&1 | grep "^stage\|quests\|Error\|Exception"
