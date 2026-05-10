import {
  Injectable,
  ConflictException,
  NotFoundException,
} from '@nestjs/common';
import { UsersRepository } from './users.repository';
import { CreateUserDto } from './dto/create-user.dto';
import { UpdateUserDto } from './dto/update-user.dto';
import { hashPassword } from '../../common/bcrypt.common';
import { UserResponseDto } from './dto/user.response.dto';

@Injectable()
export class UsersService {
  constructor(private readonly usersRepository: UsersRepository) {}

  private toUserResponse(user: {
    id: string;
    email: string;
    createdAt: Date;
    updatedAt: Date;
  }) {
    return new UserResponseDto(user);
  }

  async findAll() {
    const users = await this.usersRepository.findAll();
    return users.map((user) => this.toUserResponse(user));
  }

  async findOne(id: string) {
    const user = await this.usersRepository.findById(id);
    if (!user) throw new NotFoundException('User not found');
    return this.toUserResponse(user);
  }

  async findOneByEmail(email: string) {
    return await this.usersRepository.findByEmail(email);
  }

  async create(createUserDto: CreateUserDto) {
    const existingUser = await this.usersRepository.findByEmail(
      createUserDto.email,
    );
    if (existingUser) throw new ConflictException('Email already exists');

    const hashedPassword = await hashPassword(createUserDto.password);
    const user = await this.usersRepository.create({
      ...createUserDto,
      password: hashedPassword,
    });

    return this.toUserResponse(user);
  }

  async update(id: string, updateUserDto: UpdateUserDto) {
    const existingUser = await this.usersRepository.findById(id);
    if (!existingUser) throw new NotFoundException('User not found');

    if (updateUserDto.email && updateUserDto.email !== existingUser.email) {
      const duplicate = await this.usersRepository.findByEmail(
        updateUserDto.email,
      );
      if (duplicate) throw new ConflictException('Email already exists');
    }

    const dataToUpdate: UpdateUserDto = { ...updateUserDto };
    if (dataToUpdate.password) {
      dataToUpdate.password = await hashPassword(dataToUpdate.password);
    }

    const user = await this.usersRepository.update(id, {
      ...dataToUpdate,
      updatedAt: new Date(),
    });

    return this.toUserResponse(user);
  }

  async remove(id: string) {
    await this.findOne(id); // Ensure user exists
    return await this.usersRepository.delete(id);
  }
}
