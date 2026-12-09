// Public surface of the admin core. ui/ imports ONLY from "@core".

// Types (contract v1)
export type {
  AdminEventDetailResponse,
  AdminParticipant,
  CreateEventRequest,
  CreateExclusionRequest,
  ErrorCode,
  Event,
  EventStatus,
  Exclusion,
  Participant,
  UpdateEventRequest,
} from "./api/contract";

// Errors
export { ApiError, DEFAULT_ERROR_MESSAGES, isApiError, type ApiErrorCode } from "./api/errors";

// Provider
export { CoreProvider, createQueryClient } from "./CoreProvider";

// Hooks
export { useEvents, useEvent, useCreateEvent, useUpdateEvent, useDeleteEvent } from "./hooks/events";
export { useRemoveParticipant, useReissueToken } from "./hooks/participants";
export { useAddExclusion, useDeleteExclusion } from "./hooks/exclusions";
export { useDraw, useResetDraw, useDrawReadiness } from "./hooks/draw";

// Validation
export {
  eventFormSchema,
  eventToFormValues,
  createExclusionRequestSchema,
  validate,
  type EventFormValues,
  type FieldErrors,
  type ValidationResult,
} from "./validation/schemas";

// Utils
export { formatCents, parseBRLToCents, centsToInput } from "./utils/money";
export { shareLinkFor, shareMessageFor, recoveryLinkFor, formatEventDate, copyToClipboard } from "./utils/share";
export { groupExclusions, checkDrawReadiness, MIN_PARTICIPANTS, type ExclusionPair, type DrawIssue, type DrawReadiness } from "./utils/draw";

// Low-level (mocks/tests)
export { createAdminApi, type AdminApi } from "./api/admin";
