#!/bin/bash
# deploy-to-ec2.sh - CloudByte Solutions
# Author: AVKilian
# Created: 2026-12-04
# Purpose: Deploy scripts, data and verifier to AWS EC2.
# Usage: bash scripts/deploy-to-ec2.sh [--help] [--dry-run]
#

set -eo pipefail

DRY_RUN=false

while [[ $# -gt 0 ]]; do
    case "$1" in
        --help)
            echo "Usage: bash scripts/deploy-to-ec2.sh [--help] [--dry-run]"
            echo "Deploy scripts/, data/ and verify-ec2.sh to EC2."
            exit 0
            ;;
        --dry-run)
            DRY_RUN=true
            shift
            ;;
        *)
            echo "Error: Unknown argument: $1" >&2
            exit 1
            ;;
    esac
done

echo "===== CloudByte EC2 Deployment ====="

if [[ "$DRY_RUN" == true ]]; then
    echo "DRY RUN: ssh cloudbyte-ec2 'mkdir -p ~/cloud-course/linux-project'"
    echo "DRY RUN: scp -r scripts/ cloudbyte-ec2:'~/cloud-course/linux-project/'"
    echo "DRY RUN: scp -r data/ cloudbyte-ec2:'~/cloud-course/linux-project/'"
    echo "DRY RUN: scp verify-ec2.sh cloudbyte-ec2:'~/cloud-course/linux-project/'"
    echo "Dry run complete. Nothing was transferred."
    exit 0
fi

ssh cloudbyte-ec2 'mkdir -p ~/cloud-course/linux-project'

scp -r scripts/ cloudbyte-ec2:'~/cloud-course/linux-project/'
scp -r data/ cloudbyte-ec2:'~/cloud-course/linux-project/'
scp verify-ec2.sh cloudbyte-ec2:'~/cloud-course/linux-project/'

echo "Deployment completed successfully."
