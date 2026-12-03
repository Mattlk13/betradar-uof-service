# Build stage
FROM golang:1.23-alpine AS builder

WORKDIR /app

# 复制依赖文件
COPY go.mod go.sum ./

# 下载依赖
RUN go mod download

# 复制源代码
COPY . .

# 构建应用
RUN CGO_ENABLED=0 GOOS=linux go build -a -installsuffix cgo -o main .

# Runtime stage
FROM alpine:3.22

RUN apk --no-cache add ca-certificates \
    && addgroup -S -g 10001 uof \
    && adduser -S -D -H -u 10001 -G uof uof \
    && mkdir -p /app \
    && chown uof:uof /app

WORKDIR /app

# 从构建阶段复制二进制文件
COPY --from=builder --chown=10001:10001 /app/main .

# 复制静态文件和脚本、配置
COPY --from=builder --chown=10001:10001 /app/static ./static
COPY --from=builder --chown=10001:10001 /app/scripts ./scripts
COPY --from=builder --chown=10001:10001 /app/config ./config

# 暴露端口
EXPOSE 8080

# 运行应用
USER 10001:10001
HEALTHCHECK --interval=30s --timeout=5s --start-period=60s --retries=3 CMD wget -q -O /dev/null "http://127.0.0.1:${PORT:-8080}/api/health" || exit 1
CMD ["./main"]
