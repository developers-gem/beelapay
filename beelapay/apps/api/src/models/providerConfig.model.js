import mongoose from 'mongoose';
import { PROVIDER_SIMULATION_MODE } from '../constants/payments.js';

/**
 * Live-toggleable simulation configuration for one mock payment provider —
 * this is what the integration monitoring dashboard's admin controls write
 * to, so a demo/test can switch a provider between success, failure,
 * timeout, delayed response, duplicate callback, invalid callback, or a
 * full outage without redeploying or restarting the API process.
 */
const providerConfigSchema = new mongoose.Schema(
  {
    provider: { type: String, required: true, unique: true },
    mode: { type: String, enum: Object.values(PROVIDER_SIMULATION_MODE), default: PROVIDER_SIMULATION_MODE.SUCCESS },
    delayMs: { type: Number, default: 1500 }, // used by 'delayed' mode for when the callback arrives
    updatedBy: { type: mongoose.Schema.Types.ObjectId, ref: 'User', default: null },
  },
  { timestamps: true },
);

export const ProviderConfig = mongoose.models.ProviderConfig || mongoose.model('ProviderConfig', providerConfigSchema);
export default ProviderConfig;
