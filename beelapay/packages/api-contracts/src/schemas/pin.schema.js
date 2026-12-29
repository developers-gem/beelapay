import { z } from 'zod';

const pinString = z
  .string()
  .regex(/^\d{4,6}$/, 'PIN must be 4-6 digits');

export const createPinRequestSchema = z.object({
  pin: pinString,
});

export const verifyPinRequestSchema = z.object({
  pin: pinString,
});
