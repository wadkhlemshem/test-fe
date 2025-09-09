#!/bin/bash

# Build Fe contracts for Polkadot VM using resolc
# Usage: ./build_for_pvm.sh src/Contract.fe

if [ $# -eq 0 ]; then
    echo "Usage: $0 <fe_file>"
    echo "Example: $0 src/Main.fe"
    exit 1
fi

FE_FILE=$1
CONTRACT_NAME=$(basename "$FE_FILE" .fe)

echo "Building $FE_FILE for PVM..."

# Step 1: Compile Fe to Yul
echo "Step 1: Compiling Fe to Yul..."
fe build "$FE_FILE" --emit yul --overwrite
if [ $? -ne 0 ]; then
    echo "Error: Fe compilation failed"
    exit 1
fi

# Step 2: Fix the Yul file for resolc compatibility
echo "Step 2: Fixing Yul file for resolc..."
YUL_FILE="output/$CONTRACT_NAME/${CONTRACT_NAME}_ir.yul"
FIXED_YUL_FILE="output/$CONTRACT_NAME/${CONTRACT_NAME}_ir_fixed.yul"

# Replace escaped quotes and fix object names
sed 's/\\\"/"/g' "$YUL_FILE" | \
sed "s/object \"deploy_${CONTRACT_NAME}\\\$${CONTRACT_NAME}\"/object \"${CONTRACT_NAME}\"/" | \
sed "s/object \"${CONTRACT_NAME}\\\$${CONTRACT_NAME}\"/object \"${CONTRACT_NAME}_deployed\"/" | \
sed "s/datasize(\"${CONTRACT_NAME}\\\$${CONTRACT_NAME}\")/datasize(\"${CONTRACT_NAME}_deployed\")/" | \
sed "s/dataoffset(\"${CONTRACT_NAME}\\\$${CONTRACT_NAME}\")/dataoffset(\"${CONTRACT_NAME}_deployed\")/" \
> "$FIXED_YUL_FILE"

# Step 3: Compile with resolc
echo "Step 3: Compiling with resolc for PVM..."
resolc --yul "$FIXED_YUL_FILE" --bin --asm -o "output/$CONTRACT_NAME/" --overwrite
if [ $? -ne 0 ]; then
    echo "Error: resolc compilation failed"
    exit 1
fi

echo "Success! PVM artifacts generated in output/$CONTRACT_NAME/"
echo "- Bytecode: ${CONTRACT_NAME}_ir_fixed.yul.pvm"
echo "- Assembly: ${CONTRACT_NAME}_ir_fixed.yul.polkavm_asm"
