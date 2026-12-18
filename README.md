# Qwen 0.5B precision runner

Offline Windows x64 launcher for Qwen2.5-0.5B-Instruct, using llama.cpp.

## Run

Keep `start.bat` beside the `Qwen_Models` folder. Double-click `start.bat`, then choose a number:

1. 1-bit mixed (experimental)
2. 2-bit
3. 4-bit (recommended)
4. 8-bit
5. 16-bit
6. 32-bit

The server opens a local chat page. Close the matching llama-server window to stop it.

The launcher has no fixed output-token limit. It uses a 32,768-token context with context shifting. Long chats can still lose older context as the window fills.

## Model files

Model weights and the llama.cpp Windows runtime are not committed here. Download them from their sources and place the files named below in `Qwen_Models`. Each GGUF also contains tokenizer and model metadata.

| Precision | Expected file |
| --- | --- |
| 1-bit mixed | `Qwen2.5-0.5B-Instruct-mixed-Q1.gguf` |
| 2-bit | `Qwen2.5-0.5B-Instruct-Q2_K.gguf` |
| 4-bit | `Qwen2.5-0.5B-Instruct-Q4_K_M.gguf` |
| 8-bit | `Qwen2.5-0.5B-Instruct-Q8_0.gguf` |
| 16-bit | `Qwen2.5-0.5B-Instruct-F16.gguf` |
| 32-bit | generated from the 16-bit file on first run |

The 1-bit mixed file stores six feed-forward tensors as Q1_0 and leaves other weights at higher precision. It is experimental and may produce garbled text. The pure Q1_0 experiment is not included in the launcher.

For 32-bit, the launcher writes the converted model to `%LOCALAPPDATA%\QwenPrecision`. This requires about 2 GB free on the PC. FP32 conversion from FP16 does not restore precision lost in FP16.

## Runtime

Place the Windows x64 llama.cpp files in `Qwen_Models\runtime`, including `llama-server.exe`, its required DLLs, and `llama-quantize.exe` plus its required DLL for 32-bit conversion.

Source model: [Qwen2.5-0.5B-Instruct](https://huggingface.co/Qwen/Qwen2.5-0.5B-Instruct)  
Runtime: [llama.cpp](https://github.com/ggml-org/llama.cpp)

This repository contains launcher code and documentation. It does not contain model weights or runtime binaries.
