<p align="center">
  <a href="https://SparkDiffusion-AR.github.io/">
    <picture>
      <source media="(prefers-color-scheme: dark)" srcset=".github/assets/sparkstreamer-logo-dark.svg">
      <img src=".github/assets/sparkstreamer-logo-light.svg" alt="SparkStreamer" width="450">
    </picture>
  </a>
</p>

<p align="center">
  <b>流式音视频生成的统一加速框架，基于 MiniMax H3 33B</b><br>
  北京大学 Melon Group &nbsp;&nbsp;&nbsp; 阿里巴巴集团
</p>

<p align="center">
  <a href="https://SparkDiffusion-AR.github.io/"><img alt="Project page" src="https://img.shields.io/badge/-Project%20Page-FF6A00?logo=googlechrome&logoColor=white&labelColor=555"></a>
  <a href="https://huggingface.co/alibabagroup/SparkStreamer-H3-33B-158F-4Step-FP8"><img alt="Weights on Hugging Face" src="https://img.shields.io/badge/%F0%9F%A4%97%20Weights-SparkStreamer--H3--33B-FFD21E?labelColor=555"></a>
  <a href="https://huggingface.co/MiniMaxAI/MiniMax-H3"><img alt="Base model: MiniMax H3 33B" src="https://img.shields.io/badge/Base%20model-MiniMax%20H3%2033B-555"></a>
</p>

<p align="center"><a href="README.md">English</a> | 简体中文</p>

<p align="center">
  <a href="https://SparkDiffusion-AR.github.io/#demos">
    <img src=".github/assets/sparkstreamer-reel.webp" width="800" alt="SparkStreamer 生成的样片轮流播放">
  </a>
  <br>
  <sub>生成样片轮播（无声节选），每段都从给定的第一帧开始。带声音的完整样片见<a href="https://SparkDiffusion-AR.github.io/#demos">项目主页</a>。</sub>
</p>

## 简介

SparkStreamer 是流式音视频生成的统一加速框架。MiniMax H3 33B（330 亿参数）一次生成整段音视频，要去噪 50 步；SparkStreamer 把它改成逐块生成视频和立体声，每块只去噪 4 步。

每块是约 0.7 秒的视频，根据提示词、第一帧和相机轨迹生成。生成每一块时，从缓存只读取提示词、第一帧和前面最多 5 块，因此视频再长，每块的开销也不变。稀疏注意力和 MXFP8 量化是训练流程里的阶段，发布的模型就是加速后的模型。

项目主页上的每段样片都是从第一帧开始逐块生成的 20 秒，约 29 块。

## 从 H3 到 SparkStreamer

| 环节 | 做法 | 减少的开销 |
| --- | --- | --- |
| MiniMax H3 33B（底座） | 整段一起生成，50 步 | |
| 逐块生成 | 每块只从缓存读取前面最多 5 块 | 每块读取的上下文 |
| 4 步蒸馏 | 从 30 步的模型蒸馏到每块 4 步 | 去噪步数 |
| RoLA 稀疏注意力 | 第 3 块起，每个查询组只精确计算约 10% 的视频 token 组 | 注意力计算量 |
| MXFP8 量化感知训练 | 主干注意力和前馈层的权重和激活用 8 位 | 位宽从 16 位降到 8 位 |

生成 20 秒视频（481 帧，1344×768，24 fps）：四张 H200 上比原生 H3 快 22.0 倍（DiT 时间 33.0 秒对 726.9 秒），四张 RTX 5090 上快 25.0 倍（79.98 秒对 2,000 秒，端到端 96.62 秒）。单张 RTX 5090（32 GB）能跑完整的 33B 模型，6.6 秒的视频端到端 126.7 秒。

## 训练

SparkStreamer 的训练分七个阶段，依次进行。全程只训练附加在 H3 上的 LoRA 和 RoLA 参数，H3 本身的 330 亿参数保持冻结。阶段 1 给 H3 加上相机控制，阶段 2 到 4 把它改成逐块生成、稀疏注意力、每块 4 步；从阶段 5 起，模型在自己生成的历史上训练，并适应量化推理和更长的视频。

<p align="center">
  <img src=".github/assets/sparkstreamer-pipeline-zh.gif" width="720" alt="七个训练阶段的动画">
</p>

## 现状

本仓库只有项目主页的源码，不含模型代码和权重。代码在 [AlibabaResearch/SparkDiffusion](https://github.com/AlibabaResearch/SparkDiffusion)，权重在 [alibabagroup/SparkStreamer-H3-33B-158F-4Step-FP8](https://huggingface.co/alibabagroup/SparkStreamer-H3-33B-158F-4Step-FP8)。

## 本地预览

```bash
npm ci
npm run dev
```

推送到 `main` 后，GitHub Actions 自动构建并发布。维护说明见 [CONTRIBUTING.md](CONTRIBUTING.md)。

## 致谢

SparkStreamer 在 [MiniMax H3](https://huggingface.co/MiniMaxAI/MiniMax-H3) 33B 上后训练而成，用到了 [SolarWM](https://github.com/Junchao-cs/SolarWM)、RoLA、[SparkDiffusion](https://sparkdiffusion.github.io/)、Light Forcing、ForgeWM、Causal Forcing 与 Causal Forcing++、Self Forcing、Self Gradient Forcing 与 SGF+、DMD2 和 PRoPE 的工作，推理引擎基于 vLLM-Omni。H3 及其输出（包括页面上的样片）的使用遵守 [MiniMax H3 Community License](https://huggingface.co/MiniMaxAI/MiniMax-H3/blob/main/LICENSE)。`fonts/` 里的字体按 SIL Open Font License 1.1 授权。
