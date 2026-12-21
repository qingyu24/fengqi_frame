#import <Foundation/Foundation.h>
#import <CoreImage/CoreImage.h>
#import <ImageIO/ImageIO.h>
int main(int argc,const char **argv){ @autoreleasepool {
 if(argc!=3)return 1;
 NSString *content=[NSString stringWithUTF8String:argv[1]];
 NSURL *path=[NSURL fileURLWithPath:[NSString stringWithUTF8String:argv[2]]];
 CIFilter *f=[CIFilter filterWithName:@"CIQRCodeGenerator"];
 [f setValue:[content dataUsingEncoding:NSUTF8StringEncoding] forKey:@"inputMessage"];
 [f setValue:@"Q" forKey:@"inputCorrectionLevel"];
 CIImage *img=f.outputImage;
 if(!img)return 2;
 CGRect rect=CGRectInset(img.extent,-4,-4);
 CIImage *white=[[CIImage imageWithColor:[CIColor colorWithRed:1 green:1 blue:1]] imageByCroppingToRect:rect];
 CIImage *merged=[img imageByCompositingOverImage:white];
 CIContext *c=[CIContext contextWithOptions:@{kCIContextUseSoftwareRenderer:@YES}];
 CGImageRef plain=[c createCGImage:merged fromRect:rect];
 CGFloat length=CGRectGetWidth(rect)*18;
 CGRect canvas=CGRectMake(0,0,length,length);
 CGColorSpaceRef space=CGColorSpaceCreateDeviceGray();
 CGContextRef cg=CGBitmapContextCreate(NULL,length,length,8,0,space,(CGBitmapInfo)kCGImageAlphaNone);
 CGContextSetInterpolationQuality(cg,kCGInterpolationNone);CGContextDrawImage(cg,canvas,plain);
 CGImageRef bitmap=CGBitmapContextCreateImage(cg);
 CGImageDestinationRef out=CGImageDestinationCreateWithURL((__bridge CFURLRef)path,CFSTR("public.png"),1,NULL);
 if(!out)return 3;
 CGImageDestinationAddImage(out,bitmap,NULL);
 if(!CGImageDestinationFinalize(out))return 4;
 CIDetector *reader=[CIDetector detectorOfType:CIDetectorTypeQRCode context:c options:@{CIDetectorAccuracy:CIDetectorAccuracyHigh}];
 CIQRCodeFeature *result=(CIQRCodeFeature *)[[reader featuresInImage:[CIImage imageWithContentsOfURL:path]] firstObject];
 if(![result.messageString isEqualToString:content]) return 5;
 printf("QR_VERIFIED %s\n",result.messageString.UTF8String);return 0;
}}
