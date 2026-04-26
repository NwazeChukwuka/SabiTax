import { assertEquals } from "https://deno.land/std@0.177.0/testing/asserts.ts";
// Assuming calculation logic is in index.ts
import { calculateNTA2025 } from "./index.ts";

Deno.test("CIT Engine - NTA 2025 (New Rules)", async (t) => {
    await t.step("Small Company: Should be 0% tax if Turnover <= 100M AND Assets <= 250M", () => {
        const res = calculateNTA2025(50000000, 50000000, 100000000, false);
        assertEquals(res.companySizeClassification, 'small');
        assertEquals(res.totalTaxDue, 0);
    });

    await t.step("Large Company: Should be 30% + 4% Levy", () => {
        const res = calculateNTA2025(200000000, 100000000, 500000000, false);
        assertEquals(res.companySizeClassification, 'large');
        assertEquals(res.totalTaxDue, 34000000); // 30M CIT + 4M Levy
    });
});
