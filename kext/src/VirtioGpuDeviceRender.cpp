// VirtioGpuDevice의 3D(Venus) 준비 (WI-7.004, REQ-080, REQ-081). boot-arg `vvideo_3d=1`일 때만 쓴다.
// 지금은 feature 협상 결과와 capset만 다룬다. 컨텍스트·blob·user client는 이후 WI에서 더한다.
#include "VirtioGpuDevice.hpp"
#include "VirtioGpuDevicePrivate.hpp"

#include "VVLog.hpp"
#include "VirtioPciTransport.hpp"

namespace {
namespace v = vv::virtio;
using namespace vv::gpudevice;

// capset 응답: 헤더 뒤에 capset 바이트가 이어진다.
struct VenusCapsetResponse {
    v::gpu::CtrlHdr hdr;
    uint8_t data[v::gpu::kMaxVenusCapsetBytes];
};
static_assert(sizeof(VenusCapsetResponse) <= kCommandBufferBytes - kResponseOffset, "capset 응답이 명령 버퍼보다 크다");
} // namespace

void VirtioGpuDevice::queryCapsets()
{
    using Gpu = v::gpu::Config;
    if (mRenderDecision != v::RenderDecision::Enabled || mTransport == nullptr) {
        return;
    }
    mCapsetStatus = v::gpu::CapsetStatus::Missing;
    const uint32_t reported = mTransport->deviceRead32(offsetof(Gpu, numCapsets));
    const uint32_t count = v::gpu::capsetsToQuery(reported);
    char summary[kSummaryBytes] = {};
    size_t used = 0;
    uint32_t venusBytes = 0;
    bool venusFound = false;
    for (uint32_t index = 0; index < count; ++index) {
        v::gpu::GetCapsetInfo request{};
        request.hdr.type = static_cast<uint32_t>(v::gpu::CtrlType::CmdGetCapsetInfo);
        request.capsetIndex = index;
        v::gpu::RespCapsetInfo info{};
        if (sendCommand(&request, sizeof(request), &info, sizeof(info), v::gpu::CtrlType::RespOkCapsetInfo, index) !=
            kIOReturnSuccess) {
            mCapsetStatus = v::gpu::CapsetStatus::QueryFailed;
            break;
        }
        const int written = snprintf(summary + used, sizeof(summary) - used, "%s%u:v%u/%u", used == 0 ? "" : " ",
                                     info.capsetId, info.capsetMaxVersion, info.capsetMaxSize);
        if (written > 0 && used + static_cast<size_t>(written) < sizeof(summary)) {
            used += static_cast<size_t>(written);
        }
        if (info.capsetId == v::gpu::kCapsetIdVenus && !venusFound) {
            venusFound = true;
            venusBytes = info.capsetMaxSize;
        }
    }
    setProperty("VVCapsets", summary);
    VV_LOG_INFO("gpu: capsets reported=%u %s", reported, summary);
    if (venusFound) {
        mCapsetStatus = v::gpu::isUsableVenusSize(venusBytes) ? fetchVenusCapset(venusBytes)
                                                              : v::gpu::CapsetStatus::BadSize;
        if (mCapsetStatus == v::gpu::CapsetStatus::BadSize) {
            VV_LOG_ERR("gpu: venus capset size %u not usable", venusBytes);
        }
    }
    publishRender();
    vv::publishLog(this);
}

v::gpu::CapsetStatus VirtioGpuDevice::fetchVenusCapset(uint32_t bytes)
{
    mVenusCapsetBytes = 0;
    v::gpu::GetCapset request{};
    request.hdr.type = static_cast<uint32_t>(v::gpu::CtrlType::CmdGetCapset);
    request.capsetId = v::gpu::kCapsetIdVenus;
    request.capsetVersion = v::gpu::kVenusCapsetVersion;
    VenusCapsetResponse response{};
    const auto responseBytes = static_cast<uint32_t>(sizeof(response.hdr) + bytes);
    if (sendCommand(&request, sizeof(request), &response, responseBytes, v::gpu::CtrlType::RespOkCapset,
                    v::gpu::kCapsetIdVenus) != kIOReturnSuccess) {
        return v::gpu::CapsetStatus::QueryFailed;
    }
    mVenusWireVersion = v::gpu::venusWireVersion(response.data, bytes);
    if (mVenusWireVersion == 0) {
        return v::gpu::CapsetStatus::NoWireVersion;
    }
    bcopy(response.data, mVenusCapset, bytes);
    mVenusCapsetBytes = bytes;
    return v::gpu::CapsetStatus::Ready;
}

void VirtioGpuDevice::publishRender()
{
    char summary[kSummaryBytes];
    if (mRenderDecision == v::RenderDecision::Enabled) {
        snprintf(summary, sizeof(summary), "%s capset=%s bytes=%u wire=%u", v::renderDecisionName(mRenderDecision),
                 v::gpu::capsetStatusName(mCapsetStatus), mVenusCapsetBytes, mVenusWireVersion);
    } else {
        snprintf(summary, sizeof(summary), "%s", v::renderDecisionName(mRenderDecision));
    }
    setProperty("VVRender", summary);
    VV_LOG_INFO("gpu: render %s", summary);
}
