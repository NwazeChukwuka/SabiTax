import { assertEquals } from "https://deno.land/std@0.177.0/testing/asserts.ts";
import { calculateNTA2025, calculatePre2026 } from "./index.ts";

Deno.test("PIT Engine - NTA 2025 (New Rules)", async (t) => {
    await t.step("Should apply 0% tax for income under N1.2M threshold", () => {
        const result = calculateNTA2025(1000000, 0, 0, 0);
        assertEquals(result.taxDue, 0);
    });

    await t.step("Should calculate correct tax for known taxable income", () => {
        const result = calculateNTA2025(3000000, 0, 0, 0);
        // Band 1: 800k @ 0% = 0
        // Band 2: 2.2M @ 15% = 330,000
        assertEquals(result.taxDue, 330000);
    });
});

Deno.test("PIT Engine - Pre-2026 (Old Rules)", async (t) => {
    await t.step("Should apply CRA correctly", () => {
        const result = calculatePre2026(10000000, 0, 0);
        const expectedCRA = (10000000 * 0.20) + 200000;
        assertEquals(result.totalDeductions, expectedCRA);
    });
});
