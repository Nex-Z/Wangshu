FROM golang:1.26-alpine AS builder

WORKDIR /src
COPY go.mod go.sum ./
RUN go mod download

COPY . .
RUN CGO_ENABLED=0 GOOS=linux go build -o /bin/wangshu-server ./main.go

FROM alpine:3.22

RUN apk --no-cache add ca-certificates
WORKDIR /app
COPY --from=builder /bin/wangshu-server /app/wangshu-server

EXPOSE 8080
CMD ["/app/wangshu-server"]
