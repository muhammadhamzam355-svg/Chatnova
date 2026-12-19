export type ChatMessageKind = "text" | "image" | "video" | "audio" | "document" | "location" | "contact" | "system";
export interface UserProfile { uid: string; username: string; displayName: string; photoUrl: string | null; bio: string; createdAt: string; }
export interface ConversationSummary { id: string; type: "direct" | "group" | "community"; memberIds: string[]; title: string | null; photoUrl: string | null; lastMessage: string | null; lastMessageAt: string | null; createdBy: string; }
export interface ChatMessageDto { id: string; conversationId: string; senderId: string; text: string; kind: ChatMessageKind; createdAt: string; edited: boolean; deleted: boolean; replyToId: string | null; mediaUrl: string | null; }
export interface ApiError { code: string; message: string; requestId?: string; }
