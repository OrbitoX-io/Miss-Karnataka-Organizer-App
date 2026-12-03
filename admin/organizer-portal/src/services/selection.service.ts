import { apiFetch } from './api/api-client';
import type {
  CreateSelectionStageDto,
  SelectionStageRecord,
  SetStageResultDto
} from './api/types';

export const selectionService = {
  listStages: (eventId: string) =>
    apiFetch<SelectionStageRecord[]>(`/admin/events/${eventId}/selection/stages`),
  createStage: (eventId: string, dto: CreateSelectionStageDto) =>
    apiFetch<SelectionStageRecord>(`/admin/events/${eventId}/selection/stages`, {
      method: 'POST',
      body: dto
    }),
  setStageResult: (
    eventId: string,
    applicationId: string,
    dto: SetStageResultDto
  ) =>
    apiFetch<{
      decision: {
        id: string;
        stageId: string;
        result: string;
        createdAt: string;
      };
      application: {
        id: string;
        currentSelectionStageId: string | null;
        currentSelectionResult: string | null;
        finalOutcome: string | null;
      };
    }>(`/admin/events/${eventId}/applications/${applicationId}/stage-results`, {
      method: 'POST',
      body: dto
    })
};
