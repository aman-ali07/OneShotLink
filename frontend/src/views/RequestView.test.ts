import { beforeEach, describe, expect, it, vi } from "vitest";
import { flushPromises, mount } from "@vue/test-utils";

const getRequest = vi.fn();

vi.mock("@/lib/api", async (importOriginal) => {
  const actual = await importOriginal<typeof import("@/lib/api")>();
  return { ...actual, getRequest: (...args: unknown[]) => getRequest(...args) };
});
vi.mock("@/lib/config", () => ({ publicConfig: vi.fn().mockRejectedValue(new Error("offline")) }));
vi.mock("vue-router", async (importOriginal) => {
  const actual = await importOriginal<typeof import("vue-router")>();
  return { ...actual, useRoute: () => ({ params: { key: "key-1" } }) };
});

describe("RequestView", () => {
  beforeEach(() => {
    getRequest.mockResolvedValue({ fulfilled: false, metadata: { label: "QA", ttl: 300 } });
  });

  it("only references describedby ids that are rendered when config is unavailable", async () => {
    const { default: RequestView } = await import("./RequestView.vue");
    const wrapper = mount(RequestView, {
      global: { stubs: { RouterLink: true, RouterView: true } },
    });
    await flushPromises();

    const answer = wrapper.find("textarea");
    expect(answer.exists()).toBe(true);
    const ids = (answer.attributes("aria-describedby") ?? "").split(/\s+/).filter(Boolean);
    expect(ids).not.toContain("request-secret-limit");
    expect(ids.length).toBeGreaterThan(0);
    for (const id of ids) {
      expect(wrapper.find(`#${id}`).exists(), `missing describedby target ${id}`).toBe(true);
    }
  });
});
