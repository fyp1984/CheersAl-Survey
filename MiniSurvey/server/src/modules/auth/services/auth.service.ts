import { Injectable } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';

import { sign, verify, SignOptions } from 'jsonwebtoken';
import { StringValue } from 'ms';
import { UserService } from './user.service';
import fetch from 'node-fetch';
import { nanoid } from 'nanoid';

@Injectable()
export class AuthService {
  constructor(
    private readonly configService: ConfigService,
    private readonly userService: UserService,
  ) {}
  async generateToken({ _id, username }: { _id: string; username: string }) {
    const secret =
      this.configService.get<string>('MINI_SURVEY_JWT_SECRET') ||
      this.configService.get<string>('XIAOJU_SURVEY_JWT_SECRET');
    const expiresIn: StringValue =
      this.configService.get<StringValue>('MINI_SURVEY_JWT_EXPIRES_IN') ||
      this.configService.get<StringValue>('XIAOJU_SURVEY_JWT_EXPIRES_IN');
    const signOptions: SignOptions = {
      expiresIn,
    };
    return sign({ _id, username }, secret, signOptions);
  }

  async verifyToken(token: string) {
    let decoded;
    try {
      decoded = verify(
        token,
        this.configService.get<string>('MINI_SURVEY_JWT_SECRET') ||
          this.configService.get<string>('XIAOJU_SURVEY_JWT_SECRET'),
      );
    } catch (err) {
      throw new Error('用户凭证错误');
    }
    const user = await this.userService.getUserByUsername(decoded.username);
    if (!user) {
      throw new Error('用户不存在');
    }
    return user;
  }

  async wechatLogin(code: string) {
    const appId = this.configService.get<string>('WECHAT_APP_ID');
    const appSecret = this.configService.get<string>('WECHAT_APP_SECRET');

    if (!appId || !appSecret) {
      throw new Error('微信配置缺失');
    }

    // 1. 获取 access_token 和 openid
    const tokenUrl = `https://api.weixin.qq.com/sns/oauth2/access_token?appid=${appId}&secret=${appSecret}&code=${code}&grant_type=authorization_code`;
    const tokenRes = await fetch(tokenUrl);
    const tokenData = await tokenRes.json();

    if (tokenData.errcode) {
      throw new Error(`微信登录失败: ${tokenData.errmsg}`);
    }

    const { openid } = tokenData;

    // 2. 查找用户
    let user = await this.userService.getUserByWechatOpenId(openid);

    if (!user) {
      // 3. 自动注册
      // 注意：获取用户信息需要 snsapi_userinfo 权限，这里简化为只用 openid 注册
      // 如果需要昵称头像，需要调用 https://api.weixin.qq.com/sns/userinfo
      const randomSuffix = nanoid(6);
      user = await this.userService.createUser({
        username: `wx_${randomSuffix}`,
        password: nanoid(10), // 随机密码
        wechatOpenId: openid,
      });
    }

    // 4. 生成 Token
    const token = await this.generateToken({
      _id: user._id.toString(),
      username: user.username,
    });

    return {
      token,
      username: user.username,
    };
  }
}
