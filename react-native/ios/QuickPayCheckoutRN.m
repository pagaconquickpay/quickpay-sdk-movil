#import <React/RCTBridgeModule.h>

@interface RCT_EXTERN_MODULE(QuickPayCheckout, NSObject)
RCT_EXTERN_METHOD(pagar:(NSString *)url esquema:(NSString *)esquema sesionPrivada:(BOOL)sesionPrivada
                  resolver:(RCTPromiseResolveBlock)resolver rechazar:(RCTPromiseRejectBlock)rechazar)
RCT_EXTERN_METHOD(cerrar:(RCTPromiseResolveBlock)resolver rechazar:(RCTPromiseRejectBlock)rechazar)
RCT_EXTERN_METHOD(tomarPendiente:(RCTPromiseResolveBlock)resolver rechazar:(RCTPromiseRejectBlock)rechazar)
RCT_EXTERN_METHOD(addListener:(NSString *)evento)
RCT_EXTERN_METHOD(removeListeners:(double)cuantos)
@end
