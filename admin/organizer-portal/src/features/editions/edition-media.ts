import { getErrorMessage } from '../../services/api/error-handler';
import type { EditionMediaSlot, UpdateEventDto } from '../../services/api/types';
import { editionsService, type EditionMediaUploadStage } from '../../services/editions.service';

export const EDITION_MEDIA_OPTIONS: Array<{
  slot: EditionMediaSlot;
  assetField: 'logoAssetId' | 'coverAssetId' | 'heroAssetId';
  label: string;
  hint: string;
}> = [
  {
    slot: 'logo',
    assetField: 'logoAssetId',
    label: 'Edition logo',
    hint: 'Square artwork for the edition identity.',
  },
  {
    slot: 'cover',
    assetField: 'coverAssetId',
    label: 'Cover image',
    hint: 'Landscape artwork for edition cards and information pages.',
  },
  {
    slot: 'hero',
    assetField: 'heroAssetId',
    label: 'Hero / banner',
    hint: 'Wide image for the main edition introduction.',
  },
];

export type EditionMediaFiles = Record<EditionMediaSlot, File | null>;
export type EditionMediaAssetIds = Partial<Record<EditionMediaSlot, string>>;
export type EditionMediaErrors = Partial<Record<EditionMediaSlot, string>>;
export type EditionMediaStatuses = Partial<Record<EditionMediaSlot, string>>;

export function emptyEditionMediaFiles(): EditionMediaFiles {
  return { logo: null, cover: null, hero: null };
}

export function editionMediaUpdate(
  slot: EditionMediaSlot,
  assetId: string | null,
): Partial<UpdateEventDto> {
  switch (slot) {
    case 'logo':
      return { logoAssetId: assetId };
    case 'cover':
      return { coverAssetId: assetId };
    case 'hero':
      return { heroAssetId: assetId };
  }
}

export async function uploadSelectedEditionMedia(
  eventId: string,
  files: EditionMediaFiles,
  existingAssetIds: EditionMediaAssetIds,
  onStatus: (slot: EditionMediaSlot, status: string) => void,
): Promise<{ assetIds: EditionMediaAssetIds; errors: EditionMediaErrors }> {
  const assetIds: EditionMediaAssetIds = { ...existingAssetIds };
  const errors: EditionMediaErrors = {};

  for (const { slot, label } of EDITION_MEDIA_OPTIONS) {
    const file = files[slot];
    if (!file) continue;

    if (assetIds[slot]) {
      onStatus(slot, 'Ready to save');
      continue;
    }

    try {
      const assetId = await editionsService.uploadEditionMedia(
        eventId,
        slot,
        file,
        (stage: EditionMediaUploadStage) =>
          onStatus(slot, stage === 'uploading' ? 'Uploading image…' : 'Security check…'),
      );
      assetIds[slot] = assetId;
      onStatus(slot, 'Ready to save');
    } catch (error) {
      errors[slot] = getErrorMessage(error, `${label} upload failed.`);
      onStatus(slot, 'Upload failed');
    }
  }

  return { assetIds, errors };
}
