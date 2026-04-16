import { Injectable } from '@nestjs/common';
import { InjectRepository } from '@nestjs/typeorm';
import { MongoRepository } from 'typeorm';
import { SurveyResponse } from 'src/models/surveyResponse.entity';

@Injectable()
export class SurveyResponseService {
  constructor(
    @InjectRepository(SurveyResponse)
    private readonly surveyResponseRepository: MongoRepository<SurveyResponse>,
  ) {}

  private normalizeBeforeSave(input: any): Record<string, any> {
    try {
      let v = input;
      // 尝试最多 7 次解析，处理多层字符串包裹
      for (let i = 0; i < 7; i++) {
        if (typeof v === 'string') {
          v = JSON.parse(v);
        } else {
          break;
        }
      }
      return typeof v === 'string' ? {} : JSON.parse(JSON.stringify(v));
    } catch {
      return {};
    }
  }

  async createSurveyResponse({
    data,
    clientTime,
    diffTime,
    surveyId,
    surveyPath,
    optionTextAndId,
    channelId = undefined,
  }) {
    const safeData = this.normalizeBeforeSave(data);
    const safeOptionTextAndId =
      typeof optionTextAndId === 'string'
        ? this.normalizeBeforeSave(optionTextAndId)
        : JSON.parse(JSON.stringify(optionTextAndId || {}));
    // 轻量调试日志：类型与关键字段数
    // 使用 Logger 需通过依赖注入，这里使用 console 仅在 DEBUG 环境下输出
    if (
      process.env.MINI_SURVEY_DEBUG === '1' ||
      process.env.XIAOJU_SURVEY_DEBUG === '1'
    ) {
      // eslint-disable-next-line no-console
      console.info(
        `[DEBUG] createSurveyResponse||pageId=${surveyId}||surveyPath=${surveyPath}||dataType=${typeof safeData}||fieldCount=${Object.keys(safeData || {}).length}`,
      );
    }
    const newSubmitData = this.surveyResponseRepository.create({
      surveyPath,
      data: safeData,
      secretKeys: [],
      clientTime,
      diffTime,
      pageId: surveyId,
      optionTextAndId: safeOptionTextAndId,
      channelId,
    });

    // 提交问卷
    const res = await this.surveyResponseRepository.save(newSubmitData);
    // res是加密后的数据，需要手动调用loaded才会触发解密
    res.onDataLoaded();
    return res;
  }

  async getSurveyResponseTotalByPath(surveyPath: string) {
    const data = await this.surveyResponseRepository.find({
      where: {
        surveyPath,
      },
    });
    return (data || []).length;
  }
  async getSurveyResponseTotalByChannel({ channelId }) {
    const data = await this.surveyResponseRepository.find({
      where: {
        channelId: channelId,
      },
    });
    return (data || []).length;
  }
}
