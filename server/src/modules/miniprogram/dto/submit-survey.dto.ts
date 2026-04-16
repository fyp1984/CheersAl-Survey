import { IsArray, IsString, IsNotEmpty } from 'class-validator';

export class SubmitSurveyDto {
  @IsArray()
  answers: AnswerDto[];
}

export class AnswerDto {
  @IsString()
  @IsNotEmpty()
  questionId: string;

  @IsNotEmpty()
  value: any;
}
