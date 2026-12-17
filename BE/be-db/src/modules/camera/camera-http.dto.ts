import { IsInt, Min, IsString, Matches } from 'class-validator';

export interface CameraCandidateResponse {
  candidateId: string;
  label: string;
  box: { x1: number; y1: number; x2: number; y2: number };
  uncertainty: 'LOW' | 'MEDIUM' | 'HIGH';
}

export class CameraVersionBody {
  @IsInt() @Min(1) expectedVersion!: number;
}

export class CameraSelectionBody extends CameraVersionBody {
  @IsString() @Matches(/^[a-zA-Z0-9_-]{1,80}$/u) candidateId!: string;
}

export interface CameraResponse {
  requestId: string;
  status: string;
  version: number;
  generation: number;
  useExpiresAt: string;
  cleanupDueAt: string;
  width: number;
  height: number;
  candidates: CameraCandidateResponse[];
  selectedCandidateId: string | null;
  failureCode: string | null;
}

export interface SelectionResponse {
  requestId: string;
  candidateId: string;
  label: string;
  box: CameraCandidateResponse['box'];
  uncertainty: CameraCandidateResponse['uncertainty'];
}
