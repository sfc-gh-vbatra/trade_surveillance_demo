#!/bin/bash
# Script to convert Mermaid diagrams to images for presentations
# Requires: npm install -g @mermaid-js/mermaid-cli

echo "Converting Trade Surveillance Demo diagrams to images..."

# Create images directory
mkdir -p presentation_images

# Convert Slide 1 - Demo Sources
echo "Converting Slide 1: Demo Sources..."
mmdc -i slide_1_demo_sources.md -o presentation_images/slide_1_demo_sources.png -w 1920 -H 1080 --backgroundColor white

# Convert Slide 2 - Process Flow  
echo "Converting Slide 2: Data Process Flow..."
mmdc -i slide_2_data_process_flow.md -o presentation_images/slide_2_data_process_flow.png -w 1920 -H 1080 --backgroundColor white

# Convert Executive Summary
echo "Converting Slide 3: Executive Summary..."
mmdc -i executive_summary_slides.md -o presentation_images/slide_3_executive_summary.png -w 1920 -H 1080 --backgroundColor white

echo "✅ All diagrams converted to presentation_images/ folder"
echo "📊 Ready to insert into PowerPoint, Keynote, or Google Slides"

