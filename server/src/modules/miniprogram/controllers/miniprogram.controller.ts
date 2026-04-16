import { Controller, Get, Post, Body, Param } from '@nestjs/common';
import { MiniprogramService } from '../services/miniprogram.service';
import { ApiTags, ApiOperation, ApiParam } from '@nestjs/swagger';
import { SubmitSurveyDto } from '../dto/submit-survey.dto';

@ApiTags('miniprogram')
@Controller('/api/minisurvey/mp')
export class MiniprogramController {
  constructor(private readonly miniprogramService: MiniprogramService) {}

  @Get('/surveys')
  @ApiOperation({ summary: '获取问卷列表' })
  async getSurveyList() {
    return this.miniprogramService.getSurveyList();
  }

  @Get('/surveys/:id')
  @ApiOperation({ summary: '获取问卷详情' })
  @ApiParam({ name: 'id', description: '问卷ID' })
  async getSurveyDetail(@Param('id') id: string) {
    return this.miniprogramService.getSurveyDetail(id);
  }

  @Post('/surveys/:id/submit')
  @ApiOperation({ summary: '提交问卷并计算得分' })
  @ApiParam({ name: 'id', description: '问卷ID' })
  async submitSurvey(
    @Param('id') id: string,
    @Body() submitDto: SubmitSurveyDto,
  ) {
    return this.miniprogramService.submitSurvey(id, submitDto);
  }
}
