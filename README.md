# LabelScanner

An iOS application for scanning product labels and extracting structured product information using the device's camera.

## Motivation

I started this project to solve a problem I encountered at work, where product information has to be manually entered into a system.

The process can be repetitive and time-consuming, particularly when dealing with a large number of products. I wanted to explore whether a mobile application could automate this process by reading product labels directly through the camera.

The goal is to allow users to scan multiple products, store their information and export the collected data without having to manually type each entry.

## Current Features

- Real-time text recognition using the iPhone camera.
- Recognition of printed and handwritten product information.
- Spatial extraction of product fields using text bounding boxes.
- Orientation-aware text matching for tilted labels.
- Confidence-weighted aggregation across multiple OCR observations.
- Image cropping and preprocessing for secondary OCR experiments.
- Scan progress tracking.
- Raw and processed OCR debugging.

## Application Preview

### Successful Recognition

The application successfully extracts all five fields from a handwritten product label.

<img src="docs/images/successful-scan.webp" width="300" alt="Successful product label scan">

### Current Recognition Issues

Recognition is not always consistent, particularly when dealing with isolated handwritten digits.

In the following examples, the minimum quantity should be 6. However, the scanner either incorrectly assigns 12 to the field or fails to detect the value entirely.

<table>
  <tr>
    <td align="center">
      <img src="docs/images/incorrect-quantity.webp" width="280" alt="Incorrect minimum quantity">
    </td>
    <td align="center">
      <img src="docs/images/missing-quantity.webp" width="280" alt="Missing handwritten digit">
    </td>
  </tr>
  <tr>
    <td align="center">Incorrect field assignment</td>
    <td align="center">Missing handwritten digit</td>
  </tr>
</table>

## Technical Implementation

The application currently uses Apple's VisionKit framework for live text recognition and Vision for static image recognition.

Recognised text is processed through several stages before being displayed as structured product data.

```text
Camera
  └── Text Recognition
        └── Text Normalisation
              └── Spatial Text Processing
                    └── Field Extraction
                          └── Observation Aggregation
                                └── Product Data
```

The extracted product fields are:

| Field            | Example              |
| ---------------- | -------------------- |
| Item Number      | WBT-4052             |
| Description      | 500 ML WATER BOTTLES |
| Minimum Quantity | 14                   |
| Carton Quantity  | 140                  |
| Price            | 3.50                 |

## Challenges and Experiments

### Spatial Field Extraction

OCR does not always return text in the expected reading order. It can also group multiple lines or fields into a single recognised text block.

To address this, I implemented spatial text sorting, multiline block splitting and orientation-aware field matching using bounding box coordinates.

### Recognition Stability

Recognised values can change or disappear as the camera moves.

Rather than replacing the extracted data after every OCR update, the application accumulates observations and uses confidence-weighted scoring to determine which values to retain.

### Handwritten Character Recognition

One of the main limitations I encountered was VisionKit's inconsistent recognition of isolated handwritten digits.

I experimented with several image preprocessing techniques using cropped photographs:

- Grayscale conversion
- Contrast enhancement
- Lanczos upscaling
- Combined preprocessing

Contrast enhancement, upscaling and combined preprocessing successfully recovered a handwritten digit that was frequently missed during live recognition.

However, VisionKit does not provide direct access to its live frame preprocessing pipeline. I am currently exploring an AVFoundation-based camera implementation to apply these techniques during continuous scanning.

## Technology Stack

- Swift
- SwiftUI
- VisionKit
- Vision
- Core Image
- Git

## Development Roadmap

- [x] Live camera text recognition
- [x] Spatial field extraction
- [x] Text normalisation
- [x] Orientation-aware text matching
- [x] Confidence-weighted observation aggregation
- [x] Static image OCR
- [x] Image cropping and preprocessing
- [ ] Custom live camera pipeline using AVFoundation
- [ ] Live frame preprocessing
- [ ] Automatic label region detection
- [ ] Barcode recognition
- [ ] Product data storage
- [ ] Multiple product scanning
- [ ] CSV export
- [ ] Recognition accuracy and performance testing

## Running the Application

1. Clone this repository.
2. Open the project in Xcode.
3. Select a compatible physical iPhone as the target device.
4. Configure signing using your Apple Developer account.
5. Build and run the application.
6. Allow camera access when prompted.

## Project Status

This project is currently under active development. My current focus is improving recognition reliability before implementing product storage and data export.

The application is being developed around a real data entry workflow, with the eventual goal of reducing the amount of manual work required to record product information.

