package utils

import (
	"context"
	"crypto/subtle"
	"slices"

	"bank_proto_microservice/internal/apperr"

	"google.golang.org/grpc"
	"google.golang.org/grpc/codes"
	healthpb "google.golang.org/grpc/health/grpc_health_v1"
	"google.golang.org/grpc/metadata"
)

const rpcTokenHeader = "bank-service-token"

// RPCPeer grants a private service credential access to the specified RPCs.
type RPCPeer struct {
	Token   string
	Methods []string
}

func authorizeRPC(ctx context.Context, method string, peers []RPCPeer) error {
	// Compose healthchecks need only the unary status endpoint.
	if method == healthpb.Health_Check_FullMethodName {
		return nil
	}
	tokens := metadata.ValueFromIncomingContext(ctx, rpcTokenHeader)
	if len(tokens) == 1 && tokens[0] != "" {
		for _, peer := range peers {
			if subtle.ConstantTimeCompare([]byte(tokens[0]), []byte(peer.Token)) == 1 &&
				slices.Contains(peer.Methods, method) {
				return nil
			}
		}
	}
	return apperr.New(codes.Unauthenticated, apperr.ReasonUnauthenticated, "нет доступа к внутреннему RPC")
}

// RPCClientAuth carries the credential for one downstream, independently of HTTP headers.
func RPCClientAuth(token string) grpc.UnaryClientInterceptor {
	return func(ctx context.Context, method string, req, reply any, conn *grpc.ClientConn, invoke grpc.UnaryInvoker, opts ...grpc.CallOption) error {
		md, _ := metadata.FromOutgoingContext(ctx)
		if md == nil {
			md = metadata.MD{}
		}
		md.Set(rpcTokenHeader, token)
		return invoke(metadata.NewOutgoingContext(ctx, md), method, req, reply, conn, opts...)
	}
}
