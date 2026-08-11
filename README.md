# How to use
## 1. Install Export Templates
1) In your godot project, navigate to *Editor* &rarr; *Manage Export Templates* 
2) click *Download and Install*.

## 2. Setup the Export
1) In your godot project, navigate to: *Project* &rarr; *Export..*
2) click *Add..* &rarr; *iOS*.
3) In the *options* tab, fill out *App Store Team Id* and *Bundle Identifier*. Note: these can be anything but must be filled.

## 3. Setup and run action
1) Push your project, make sure your godot project is in the root dir (there should be export_presets.cfg).
2) Example usage:
```yml
on:
  push:

jobs:
  build-ios:
    runs-on: macos-latest

    steps:
      - name: Checkout Code
        uses: actions/checkout@v4

      - uses: gamekiller2048/Godot-Unsigned-IOS@v1
        # with:
          # godot-version: ""
          # godot-flavor: ""
          # export-name: ""
          # configuration: ""
```
3) download the IPA via generated artifact

## 4. Sideload the IPA
There are many ways to do this, I've personally tried *Sideloadly* and it works well.