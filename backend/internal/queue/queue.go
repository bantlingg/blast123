package queue

import (
	"context"
	"encoding/base64"
	"encoding/json"
	"fmt"
	"time"

	"github.com/google/uuid"
	"github.com/redis/go-redis/v9"
)

// celeryMessage is the Celery protocol v2 Redis envelope.
type celeryMessage struct {
	Body            string         `json:"body"`
	ContentType     string         `json:"content-type"`
	ContentEncoding string         `json:"content-encoding"`
	Headers         celeryHeaders  `json:"headers"`
	Properties      celeryProps    `json:"properties"`
}

type celeryHeaders struct {
	Lang        string `json:"lang"`
	Task        string `json:"task"`
	ID          string `json:"id"`
	RootID      string `json:"root_id"`
	ParentID    any    `json:"parent_id"`
	Group       any    `json:"group"`
	Retries     int    `json:"retries"`
	Origin      string `json:"origin"`
}

type celeryProps struct {
	CorrelationID string           `json:"correlation_id"`
	ReplyTo       string           `json:"reply_to"`
	DeliveryMode  int              `json:"delivery_mode"`
	DeliveryInfo  celeryDelivery   `json:"delivery_info"`
	Priority      int              `json:"priority"`
	BodyEncoding  string           `json:"body_encoding"`
	DeliveryTag   string           `json:"delivery_tag"`
}

type celeryDelivery struct {
	Exchange   string `json:"exchange"`
	RoutingKey string `json:"routing_key"`
}

type Queue struct {
	rdb *redis.Client
}

func New(rdb *redis.Client) *Queue {
	return &Queue{rdb: rdb}
}

func (q *Queue) EnqueueOCR(ctx context.Context, jobID, blastPassportID string) error {
	return q.push(ctx, "workers.tasks.ocr_passport", jobID, map[string]any{
		"job_id":            jobID,
		"blast_passport_id": blastPassportID,
	})
}

func (q *Queue) EnqueueSegmentation(ctx context.Context, jobID, mediaAssetID string) error {
	return q.push(ctx, "workers.tasks.run_segmentation", jobID, map[string]any{
		"job_id":         jobID,
		"media_asset_id": mediaAssetID,
	})
}

func (q *Queue) push(ctx context.Context, taskName, jobID string, kwargs map[string]any) error {
	taskID := fmt.Sprintf("%s-%d", jobID, time.Now().UnixNano())

	// Celery protocol v2 body: [[args], {kwargs}, {"callbacks":null,"errbacks":null,"chain":null,"chord":null}]
	bodySlice := []any{[]any{}, kwargs, map[string]any{"callbacks": nil, "errbacks": nil, "chain": nil, "chord": nil}}
	bodyBytes, err := json.Marshal(bodySlice)
	if err != nil {
		return err
	}
	bodyB64 := base64.StdEncoding.EncodeToString(bodyBytes)

	msg := celeryMessage{
		Body:            bodyB64,
		ContentType:     "application/json",
		ContentEncoding: "utf-8",
		Headers: celeryHeaders{
			Lang:     "py",
			Task:     taskName,
			ID:       taskID,
			RootID:   taskID,
			ParentID: nil,
			Group:    nil,
			Retries:  0,
			Origin:   "go@blast-analysis",
		},
		Properties: celeryProps{
			CorrelationID: taskID,
			ReplyTo:       uuid.NewString(),
			DeliveryMode:  2,
			DeliveryInfo:  celeryDelivery{Exchange: "", RoutingKey: "default"},
			Priority:      0,
			BodyEncoding:  "base64",
			DeliveryTag:   uuid.NewString(),
		},
	}

	b, err := json.Marshal(msg)
	if err != nil {
		return err
	}
	return q.rdb.LPush(ctx, "default", string(b)).Err()
}
