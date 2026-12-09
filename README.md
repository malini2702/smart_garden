# SmartGarden AI

An offline-first mobile app that diagnoses plant diseases from a leaf photo, tracks the health of your garden over time, and gives care advice with local weather and spoken guidance.

Built with Flutter (Material Design 3) as the final-year project for 6CS007 Project and Professionalism.

## Features

- **Scan a leaf**: take a photo with the camera or pick one from the gallery. A frame on the camera marks the exact area that is analysed.
- **On-device diagnosis**: the app shows the disease, confidence, severity and visual symptoms. Photos never leave the phone and no internet connection is needed.
- **Honest when unsure**: low-confidence results are shown as "Unrecognised plant" with advice to rescan, rather than a guess.
- **Care recommendations**: watering, light and step-by-step treatment advice for each diagnosis.
- **Read Aloud**: results and advice can be spoken using the device's text-to-speech.
- **My Garden**: save plants, link scans to them, and edit or delete them.
- **Scan History**: every past scan, filterable by severity and by whether it is linked to a plant.
- **Health Dashboard**: plant counts by health status, plants that need attention, and whether each plant is improving or worsening.
- **Weather and daily tips**: local weather with an animated day/night icon, and a new plant-care tip each day.
- **Settings**: light, dark or system theme, Celsius or Fahrenheit, voice speed and pitch, and Clear Garden Data.