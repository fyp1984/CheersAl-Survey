import { Injectable, NotFoundException } from '@nestjs/common';
import { InjectRepository } from '@nestjs/typeorm';
import { MongoRepository } from 'typeorm';
import { SurveyMeta } from 'src/models/surveyMeta.entity';
import { SurveyConf } from 'src/models/surveyConf.entity';
import { RECORD_STATUS } from 'src/enums';
import { SubmitSurveyDto } from '../dto/submit-survey.dto';
import { ObjectId } from 'mongodb';

@Injectable()
export class MiniprogramService {
  constructor(
    @InjectRepository(SurveyMeta)
    private readonly surveyMetaRepository: MongoRepository<SurveyMeta>,
    @InjectRepository(SurveyConf)
    private readonly surveyConfRepository: MongoRepository<SurveyConf>,
  ) {}

  async getSurveyList() {
    // 查询所有已发布且未删除的问卷
    const surveys = await this.surveyMetaRepository.find({
      where: {
        'curStatus.status': RECORD_STATUS.PUBLISHED,
        isDeleted: { $ne: true },
      },
      order: {
        createdAt: -1,
      },
    });

    const result = surveys.map((survey) => ({
      id: survey._id.toString(),
      title: survey.title,
      description: survey.remark || '',
    }));

    return {
      code: 0,
      data: result,
    };
  }

  async getSurveyDetail(id: string) {
    const survey = await this.surveyMetaRepository.findOne({
      where: { _id: new ObjectId(id) },
    });

    if (!survey) {
      throw new NotFoundException('问卷不存在');
    }

    const conf = await this.surveyConfRepository.findOne({
      where: { pageId: id },
    });

    const questions = (conf?.code?.dataConf?.dataList || []).map((item) => {
      // 尝试从 item 中获取 scoreConfig，如果类型定义中没有，则可能存储在 extra 字段
      // 这里假设数据结构中可能存在 scoreConfig
      const scoreConfig = (item as any).scoreConfig || null;
      return {
        id: item.field,
        type: item.type,
        text: item.title,
        options: item.options || [],
        scoreConfig,
      };
    });

    return {
      code: 0,
      data: {
        id: survey._id.toString(),
        title: survey.title,
        description: survey.remark || '',
        questions,
      },
    };
  }

  async submitSurvey(id: string, submitDto: SubmitSurveyDto) {
    const conf = await this.surveyConfRepository.findOne({
      where: { pageId: id },
    });

    if (!conf) {
      throw new NotFoundException('问卷配置不存在');
    }

    const questionMap = new Map();
    (conf?.code?.dataConf?.dataList || []).forEach((q) => {
      questionMap.set(q.field, q);
    });

    let totalScore = 0;

    for (const answer of submitDto.answers) {
      const question = questionMap.get(answer.questionId);
      if (question) {
        // 计算逻辑：
        // 1. 如果 question 有 scoreConfig，尝试根据 value 匹配分数
        // 2. 假设 scoreConfig 是一个对象，key 为 option 的 hash 或 value，value 为分数
        // 3. 或者假设 options 数组中每个 option 有 score 字段 (不在标准 interface 中，但可能存在)

        // 策略A: 检查 question.scoreConfig
        const scoreConfig = (question as any).scoreConfig;
        
        if (scoreConfig) {
          // 假设 value 是选项 hash
          if (scoreConfig[answer.value]) {
            totalScore += Number(scoreConfig[answer.value]) || 0;
          }
        } 
        // 策略B: 检查 options 中的 quota 字段 (有些系统用 quota 存分数) 或 extra 字段
        else if (question.options) {
           // 如果 answer.value 是数组 (多选)
           if (Array.isArray(answer.value)) {
             answer.value.forEach(val => {
               const opt = question.options.find(o => o.hash === val);
               if (opt && (opt as any).score) {
                 totalScore += Number((opt as any).score) || 0;
               }
             });
           } else {
             // 单选
             const opt = question.options.find(o => o.hash === answer.value);
             if (opt && (opt as any).score) {
               totalScore += Number((opt as any).score) || 0;
             }
           }
        }
      }
    }

    // 计算等级
    let level = 'C';
    let message = '继续加油';
    if (totalScore >= 80) {
      level = 'A';
      message = '非常优秀';
    } else if (totalScore >= 60) {
      level = 'B';
      message = '良好';
    }

    return {
      code: 0,
      data: {
        totalScore,
        level,
        message,
      },
    };
  }
}
