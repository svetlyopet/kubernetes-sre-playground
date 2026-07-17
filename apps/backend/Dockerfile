FROM golang:1.22-alpine AS builder

WORKDIR /src
RUN apk add --no-cache git ca-certificates

COPY go.mod go.sum ./
RUN go mod download

COPY . .
RUN CGO_ENABLED=0 GOOS=linux go build -ldflags="-s -w" -o /backend .

FROM gcr.io/distroless/static-debian12:nonroot

COPY --from=builder /backend /backend

USER nonroot:nonroot
EXPOSE 8080
ENTRYPOINT ["/backend"]
