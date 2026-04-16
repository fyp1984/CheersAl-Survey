import { MiddlewareConsumer, Module } from '@nestjs/common';

import { ResponseSecurityPlugin } from './securityPlugin/responseSecurityPlugin';
import { SurveyUtilPlugin } from './securityPlugin/surveyUtilPlugin';

import { TypeOrmModule } from '@nestjs/typeorm';
import { ConfigModule, ConfigService } from '@nestjs/config';
import { ServeStaticModule } from '@nestjs/serve-static';
import { SurveyModule } from './modules/survey/survey.module';
import { SurveyResponseModule } from './modules/surveyResponse/surveyResponse.module';
import { AuthModule } from './modules/auth/auth.module';
import { MessageModule } from './modules/message/message.module';
import { FileModule } from './modules/file/file.module';
import { WorkspaceModule } from './modules/workspace/workspace.module';
import { UpgradeModule } from './modules/upgrade/upgrade.module';

import { join } from 'path';

import { APP_FILTER } from '@nestjs/core';
import { HttpExceptionsFilter } from './exceptions/httpExceptions.filter';

import { Captcha } from './models/captcha.entity';
import { User } from './models/user.entity';
import { SurveyMeta } from './models/surveyMeta.entity';
import { SurveyConf } from './models/surveyConf.entity';
import { SurveyHistory } from './models/surveyHistory.entity';
import { ResponseSchema } from './models/responseSchema.entity';
import { Counter } from './models/counter.entity';
import { SurveyResponse } from './models/surveyResponse.entity';
import { SurveyGroup } from './models/surveyGroup.entity';
import { ClientEncrypt } from './models/clientEncrypt.entity';
import { Word } from './models/word.entity';
import { MessagePushingTask } from './models/messagePushingTask.entity';
import { MessagePushingLog } from './models/messagePushingLog.entity';
import { WorkspaceMember } from './models/workspaceMember.entity';
import { Workspace } from './models/workspace.entity';
import { Collaborator } from './models/collaborator.entity';
import { DownloadTask } from './models/downloadTask.entity';
import { Session } from './models/session.entity';

import { LoggerProvider } from './logger/logger.provider';
import { PluginManagerProvider } from './securityPlugin/pluginManager.provider';
import { LogRequestMiddleware } from './middlewares/logRequest.middleware';
import { PluginManager } from './securityPlugin/pluginManager';
import { Logger } from './logger';
import { Channel } from './models/channel.entity';
import { ChannelModule } from './modules/channel/channel.module';
import { AppManagerModule } from './modules/appManager/appManager.module';
import { MiniprogramModule } from './modules/miniprogram/miniprogram.module';

@Module({
  imports: [
    ConfigModule.forRoot({
      envFilePath: [`.env.${process.env.NODE_ENV}`, `.env`], // 优先加载环境专属配置，不存在时回退到根 .env
      isGlobal: true, // 使配置模块在应用的任何地方可用
    }),
    TypeOrmModule.forRootAsync({
      imports: [ConfigModule],
      inject: [ConfigService],
      useFactory: async (configService: ConfigService) => {
        const rawUrl =
          configService.get<string>('MINI_SURVEY_MONGO_URL') ||
          configService.get<string>('XIAOJU_SURVEY_MONGO_URL');
        const url = rawUrl ? rawUrl.replace(/^"+|"+$/g, '') : '';
        const authSource =
          (await configService.get<string>(
            'MINI_SURVEY_MONGO_AUTH_SOURCE',
          )) ||
          (await configService.get<string>(
            'XIAOJU_SURVEY_MONGO_AUTH_SOURCE',
          )) ||
          '';
        const database =
          (await configService.get<string>('MINI_SURVEY_MONGO_DB_NAME')) ||
          (await configService.get<string>('XIAOJU_SURVEY_MONGO_DB_NAME')) ||
          '';
        const ret: Record<string, any> = {
          type: 'mongodb',
          // 增加连接超时配置，适应容器网络初始化慢的情况
          connectTimeoutMS: 30000,
          socketTimeoutMS: 30000,
          serverSelectionTimeoutMS: 30000,
          url,
          useNewUrlParser: true,
          entities: [
            Captcha,
            User,
            SurveyMeta,
            SurveyConf,
            SurveyHistory,
            SurveyResponse,
            SurveyGroup,
            Counter,
            ResponseSchema,
            ClientEncrypt,
            Word,
            MessagePushingTask,
            MessagePushingLog,
            Workspace,
            WorkspaceMember,
            Collaborator,
            DownloadTask,
            Session,
            Channel,
          ],
        };
        if (authSource) {
          ret.authSource = authSource;
        }
        if (database) {
          ret.database = database;
        }
        return ret;
      },
    }),
    AuthModule,
    SurveyModule,
    SurveyResponseModule,
    ServeStaticModule.forRootAsync({
      useFactory: async () => {
        return [
          {
            rootPath: join(process.cwd(), '..', 'web', 'dist'),
          },
          {
            rootPath: join(process.cwd(), 'public'),
          },
        ];
      },
    }),
    MessageModule,
    FileModule,
    WorkspaceModule,
    UpgradeModule,
    ChannelModule,
    AppManagerModule,
    MiniprogramModule,
  ],
  controllers: [],
  providers: [
    {
      provide: APP_FILTER,
      useClass: HttpExceptionsFilter,
    },
    LoggerProvider,
    PluginManagerProvider,
  ],
})
export class AppModule {
  constructor(
    private readonly configService: ConfigService,
    private readonly pluginManager: PluginManager,
  ) {}
  configure(consumer: MiddlewareConsumer) {
    consumer.apply(LogRequestMiddleware).forRoutes('*');
  }
  onModuleInit() {
    this.pluginManager.registerPlugin(
      new ResponseSecurityPlugin(
        this.configService.get<string>(
          'MINI_SURVEY_RESPONSE_AES_ENCRYPT_SECRET_KEY',
        ) ||
          this.configService.get<string>(
            'XIAOJU_SURVEY_RESPONSE_AES_ENCRYPT_SECRET_KEY',
          ),
      ),
      new SurveyUtilPlugin(),
    );
    Logger.init({
      filename:
        this.configService.get<string>('MINI_SURVEY_LOGGER_FILENAME') ||
        this.configService.get<string>('XIAOJU_SURVEY_LOGGER_FILENAME'),
    });
  }
}
