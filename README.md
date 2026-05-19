# pipeline-_mips_processor

A 5-stage pipelined MIPS processor implemented in VHDL/Verilog. This repository contains the source hardware description files, testbenches, and configuration scripts required to simulate the processor.

---

## Prerequisites

To extract and run this project, you will need:
* An archive utility (like 7-Zip, WinRAR, or tar) to decompress the files.
* **Aldec Active-HDL** or **Aldec Riviera-PRO** installed on your system.
* The Aldec executable added to your system environment variables (optional, for CLI execution).

---

## Getting Started

### 1. Decompressing the Project Files

If the project files are compressed (e.g., `.zip`, `.rar`, `.tar.gz`), follow these steps based on your operating system:

#### Using Command Line (Windows/Linux)
* **Windows (PowerShell):**
  ```powershell
  Expand-Archive -Path .\project_files.zip -DestinationPath .\pipeline_mips
