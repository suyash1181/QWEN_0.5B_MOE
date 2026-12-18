# Qwen 0.5B Windows launcher

This is a Windows x64 CPU launcher for **Qwen2.5-0.5B-Instruct**. The repository name contains “MOE,” but this checkpoint is the regular dense 0.5B model, not a mixture-of-experts model.

## Start

1. Download the latest repository ZIP and extract the whole folder.
2. Double-click `start.bat`.
3. Choose a precision from 1 to 6.

The first run downloads the selected model and the llama.cpp CPU runtime. Downloads are verified by size and SHA-256 before they are used. Leave the command window open until the browser chat page opens. The model and runtime stay beside the launcher, so later starts do not need to download them again.

| Choice | Weights | Notes |
| --- | --- | --- |
| 1 | IQ1_M, about 303 MiB | Experimental, lowest quality |
| 2 | Q2_K, about 323 MiB | Strong quality loss |
| 3 | Q4_K_M, about 379 MiB | Recommended balance |
| 4 | Q8_0, about 506 MiB | The option that previously failed because its file was absent |
| 5 | FP16, about 948 MiB | Larger download and RAM use |
| 6 | FP32, about 1.85 GiB | Downloads FP16, then converts locally; needs about 2 GB extra disk space |

The 32-bit option means 32-bit floating-point model weights. There is no 64-bit weight option. The runtime itself is for 64-bit Windows.

Generation has no fixed output-token count (`-n -1`), but it is not infinite: the model has a 32,768-token context. Context shifting makes longer chats possible by dropping older context when the window fills.

The launcher downloads public model files from [Hugging Face](https://huggingface.co/) and the CPU runtime from [llama.cpp releases](https://github.com/ggml-org/llama.cpp/releases). The repo ZIP contains the small launcher files; it does not contain multi-hundred-megabyte weights.

