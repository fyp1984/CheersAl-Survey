import { Module } from '@nestjs/common';
import { TypeOrmModule } from '@nestjs/typeorm';
import { MiniprogramController } from './controllers/miniprogram.controller';
import { MiniprogramService } from './services/miniprogram.service';
import { SurveyMeta } from 'src/models/surveyMeta.entity';
import { SurveyConf } from 'src/models/surveyConf.entity';

@Module({
  imports: [TypeOrmModule.forFeature([SurveyMeta, SurveyConf])],
  controllers: [MiniprogramController],
  providers: [MiniprogramService],
})
export class MiniprogramModule {}
