# Stage 1: Build environment
FROM nvidia/cuda:13.0.0-devel-ubuntu24.04 AS builder

RUN apt-get update && apt-get install -y \
    git \
    build-essential \
    cmake \
    curl \
    libcurl4-openssl-dev \
    libssl-dev \
    pkg-config \
    pciutils \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /app
RUN git clone -b b8665 https://github.com/ggml-org/llama.cpp.git

RUN cmake llama.cpp -B llama.cpp/build \
    -DBUILD_SHARED_LIBS=OFF \
    -DGGML_CUDA=ON \
    -DGGML_CURL=ON \
    -DGGML_CUDA_FA_ALL_QUANTS=ON \
    -DCMAKE_CUDA_ARCHITECTURES=120a

RUN cmake --build llama.cpp/build --config Release -j$(nproc) --clean-first \
    --target llama-cli \
    --target llama-mtmd-cli \
    --target llama-server \
    --target llama-gguf-split

FROM nvidia/cuda:13.0.0-runtime-ubuntu24.04

RUN apt-get update && apt-get install -y libcurl4 curl libgomp1 && rm -rf /var/lib/apt/lists/*

WORKDIR /app
COPY --from=builder /app/llama.cpp/build/bin/llama-* /usr/local/bin/

ENV LLAMA_ARG_HOST=0.0.0.0
ENV LLAMA_ARG_PORT=8080

EXPOSE 8080

ENTRYPOINT ["llama-server"]