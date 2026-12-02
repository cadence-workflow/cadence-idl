// Copyright (c) 2017 Uber Technologies, Inc.
//
// Permission is hereby granted, free of charge, to any person obtaining a copy
// of this software and associated documentation files (the "Software"), to deal
// in the Software without restriction, including without limitation the rights
// to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
// copies of the Software, and to permit persons to whom the Software is
// furnished to do so, subject to the following conditions:
//
// The above copyright notice and this permission notice shall be included in
// all copies or substantial portions of the Software.
//
// THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
// IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
// FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
// AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
// LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
// OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN
// THE SOFTWARE.

namespace java com.uber.cadence.replicator

include "shared.thrift"

enum ReplicationTaskType {
  Domain
  History
  SyncShardStatus
  SyncActivity
  HistoryMetadata
  HistoryV2
  FailoverMarker
  SemaphoreMetadata
  WorkflowPreparingEnded
}

enum DomainOperation {
  Create
  Update
  Delete
}

struct DomainTaskAttributes {
  05: optional DomainOperation domainOperation
  10: optional string id
  20: optional shared.DomainInfo info
  30: optional shared.DomainConfiguration config
  40: optional shared.DomainReplicationConfiguration replicationConfig
  50: optional i64 (js.type = "Long") configVersion
  60: optional i64 (js.type = "Long") failoverVersion
  70: optional i64 (js.type = "Long") previousFailoverVersion
}

struct SemaphoreMetadataTaskAttributes {
  10: optional string domainId
  20: optional string semaphoreName
  30: optional i32 capacity
  40: optional i32 bucketCapacity
}

struct SyncShardStatusTaskAttributes {
  10: optional string sourceCluster
  20: optional i64 (js.type = "Long") shardId
  30: optional i64 (js.type = "Long") timestamp
}

struct SyncActivityTaskAttributes {
  10: optional string domainId
  20: optional string workflowId
  30: optional string runId
  40: optional i64 (js.type = "Long") version
  50: optional i64 (js.type = "Long") scheduledId
  60: optional i64 (js.type = "Long") scheduledTime
  70: optional i64 (js.type = "Long") startedId
  80: optional i64 (js.type = "Long") startedTime
  90: optional i64 (js.type = "Long") lastHeartbeatTime
  100: optional binary details
  110: optional i32 attempt
  120: optional string lastFailureReason
  130: optional string lastWorkerIdentity
  140: optional binary lastFailureDetails
  145: optional shared.FailureOptions lastFailureOptions
  150: optional shared.VersionHistory versionHistory
}

struct HistoryTaskV2Attributes {
  05: optional i64 (js.type = "Long") taskId
  10: optional string domainId
  20: optional string workflowId
  30: optional string runId
  40: optional list<shared.VersionHistoryItem> versionHistoryItems
  50: optional shared.DataBlob events
  // new run events does not need version history since there is no prior events
  70: optional shared.DataBlob newRunEvents
}

struct FailoverMarkerAttributes{
	10: optional string domainID
	20: optional i64 (js.type = "Long") failoverVersion
	30: optional i64 (js.type = "Long") creationTime
}

struct FailoverMarkers{
	10: optional list<FailoverMarkerAttributes> failoverMarkers
}

// WorkflowPreparingEndedTaskAttributes tells the standby clusters that the preparing phase of a
// run ended, for example when a workflow import ends. While a run is preparing, it does not run
// and it accepts no change. Its events replicate to the standby clusters like other events, but
// no event marks the end of the preparing phase, so this task carries it.
// The receiver takes the run out of the preparing phase and gets the state of the run from its
// own history. The version history is the current branch of the run when the preparing phase
// ended. The receiver uses it to make sure that its own history has the same events before it
// changes the state.
struct WorkflowPreparingEndedTaskAttributes {
  10: optional string domainId
  20: optional string workflowId
  30: optional string runId
  40: optional shared.VersionHistory versionHistory
}

struct ReplicationTask {
  10: optional ReplicationTaskType taskType
  11: optional i64 (js.type = "Long") sourceTaskId
  20: optional DomainTaskAttributes domainTaskAttributes
  40: optional SyncShardStatusTaskAttributes syncShardStatusTaskAttributes
  50: optional SyncActivityTaskAttributes syncActivityTaskAttributes
  70: optional HistoryTaskV2Attributes historyTaskV2Attributes
  80: optional FailoverMarkerAttributes failoverMarkerAttributes
  90: optional i64 (js.type = "Long") creationTime
  100: optional SemaphoreMetadataTaskAttributes semaphoreMetadataTaskAttributes
  110: optional WorkflowPreparingEndedTaskAttributes workflowPreparingEndedTaskAttributes
}

struct ReplicationToken {
  10: optional i32 shardID
  // lastRetrivedMessageId is where the next fetch should begin with
  20: optional i64 (js.type = "Long") lastRetrievedMessageId
  // lastProcessedMessageId is the last messageId that is processed on the passive side.
  // This can be different than lastRetrievedMessageId if passive side supports prefetching messages.
  30: optional i64 (js.type = "Long") lastProcessedMessageId
}

struct SyncShardStatus {
  10: optional i64 (js.type = "Long") timestamp
}

struct ReplicationMessages {
  10: optional list<ReplicationTask> replicationTasks
  // This can be different than the last taskId in the above list, because sender can decide to skip tasks (e.g. for completed workflows).
  20: optional i64 (js.type = "Long") lastRetrievedMessageId
  30: optional bool hasMore // Hint for flow control
  40: optional SyncShardStatus syncShardStatus
}

struct ReplicationTaskInfo {
  10: optional string domainID
  20: optional string workflowID
  30: optional string runID
  40: optional i16 taskType
  50: optional i64 (js.type = "Long") taskID
  60: optional i64 (js.type = "Long") version
  70: optional i64 (js.type = "Long") firstEventID
  80: optional i64 (js.type = "Long") nextEventID
  90: optional i64 (js.type = "Long") scheduledID
}

struct GetReplicationMessagesRequest {
  10: optional list<ReplicationToken> tokens
  20: optional string clusterName
}

struct GetReplicationMessagesResponse {
  10: optional map<i32, ReplicationMessages> messagesByShard
}

struct GetDomainReplicationMessagesRequest {
  // lastRetrievedMessageId is where the next fetch should begin with
  10: optional i64 (js.type = "Long") lastRetrievedMessageId
  // lastProcessedMessageId is the last messageId that is processed on the passive side.
  // This can be different than lastRetrievedMessageId if passive side supports prefetching messages.
  20: optional i64 (js.type = "Long") lastProcessedMessageId
  // clusterName is the name of the pulling cluster
  30: optional string clusterName
}

struct GetDomainReplicationMessagesResponse {
  10: optional ReplicationMessages messages
}

struct GetDLQReplicationMessagesRequest {
  10: optional list<ReplicationTaskInfo> taskInfos
}

struct GetDLQReplicationMessagesResponse {
  10: optional list<ReplicationTask> replicationTasks
}

enum DLQType {
  Replication,
  Domain,
}

struct ReadDLQMessagesRequest{
  10: optional DLQType type
  20: optional i32 shardID
  30: optional string sourceCluster
  40: optional i64 (js.type = "Long") inclusiveEndMessageID
  50: optional i32 maximumPageSize
  60: optional binary nextPageToken
}

struct ReadDLQMessagesResponse{
  10: optional DLQType type
  20: optional list<ReplicationTask> replicationTasks
  30: optional binary nextPageToken
  40: optional list<ReplicationTaskInfo> replicationTasksInfo
}

struct PurgeDLQMessagesRequest{
  10: optional DLQType type
  20: optional i32 shardID
  30: optional string sourceCluster
  40: optional i64 (js.type = "Long") inclusiveEndMessageID
}

struct MergeDLQMessagesRequest{
  10: optional DLQType type
  20: optional i32 shardID
  30: optional string sourceCluster
  40: optional i64 (js.type = "Long") inclusiveEndMessageID
  50: optional i32 maximumPageSize
  60: optional binary nextPageToken
}

struct MergeDLQMessagesResponse{
  10: optional binary nextPageToken
}
