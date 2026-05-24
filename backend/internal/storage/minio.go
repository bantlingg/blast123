package storage

import (
	"context"
	"net/url"
	"time"

	"github.com/minio/minio-go/v7"
	"github.com/minio/minio-go/v7/pkg/credentials"
)

type Client struct {
	mc *minio.Client
}

func NewClient(endpoint, accessKey, secretKey string, useSSL bool) (*Client, error) {
	mc, err := minio.New(endpoint, &minio.Options{
		Creds:  credentials.NewStaticV4(accessKey, secretKey, ""),
		Secure: useSSL,
	})
	if err != nil {
		return nil, err
	}
	return &Client{mc: mc}, nil
}

const (
	uploadTTL   = 15 * time.Minute
	downloadTTL = 1 * time.Hour
)

func (c *Client) UploadPresignedURL(ctx context.Context, bucket, objectKey string) (string, error) {
	u, err := c.mc.PresignedPutObject(ctx, bucket, objectKey, uploadTTL)
	if err != nil {
		return "", err
	}
	return u.String(), nil
}

func (c *Client) DownloadPresignedURL(ctx context.Context, bucket, objectKey string) (string, error) {
	params := make(url.Values)
	u, err := c.mc.PresignedGetObject(ctx, bucket, objectKey, downloadTTL, params)
	if err != nil {
		return "", err
	}
	return u.String(), nil
}

func (c *Client) HealthCheck(ctx context.Context) error {
	_, err := c.mc.BucketExists(ctx, "reports")
	return err
}
